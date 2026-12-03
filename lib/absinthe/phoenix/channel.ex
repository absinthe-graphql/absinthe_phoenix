defmodule Absinthe.Phoenix.Channel do
  use Phoenix.Channel
  require Logger
  alias Absinthe.Phoenix.Presence

  @moduledoc false

  @doc false
  def __using__(_) do
    raise """
    ----------------------------------------------
    You should `use Absinthe.Phoenix.Socket`
    ----------------------------------------------
    """
  end

  @doc false
  def join("__absinthe__:control", _, socket) do
    schema = socket.assigns[:__absinthe_schema__]
    pipeline = socket.assigns[:__absinthe_pipeline__]
    gc_interval = socket.assigns[:__absinthe_gc_interval__]

    absinthe_config = Map.get(socket.assigns, :absinthe, %{})

    opts =
      absinthe_config
      |> Map.get(:opts, [])
      |> Keyword.update(:context, %{pubsub: socket.endpoint}, fn context ->
        Map.put_new(context, :pubsub, socket.endpoint)
      end)

    absinthe_config =
      put_in(absinthe_config[:opts], opts)
      |> Map.update(:schema, schema, & &1)

    absinthe_config =
      absinthe_config
      |> Map.put(:pipeline, pipeline || {__MODULE__, :default_pipeline})
      |> Map.put(:gc_interval, gc_interval)

    unless gc_interval == nil do
      Process.send_after(self(), :gc, gc_interval)
    end

    send(self(), :after_join)

    socket = socket |> assign(:absinthe, absinthe_config)
    {:ok, socket}
  end

  @doc false
  def handle_in("doc", payload, socket) do
    config = socket.assigns[:absinthe]

    with variables when is_map(variables) <- extract_variables(payload) do
      opts = Keyword.put(config.opts, :variables, variables)

      query = Map.get(payload, "query", "")

      Absinthe.Logger.log_run(:debug, {
        query,
        config.schema,
        [],
        opts
      })

      {reply, socket} = run_doc(socket, query, config, opts)

      ## Message ourselves to tell the server the client is ready to receive data now
      ## Note, the below message will not be executed until this current message is finished
      ## since they are part of the same GenServer.
      handler =
        socket.assigns
        |> Map.get(:absinthe, %{})
        |> Map.get(:opts, [])
        |> Keyword.get(:context, %{handler: nil})
        |> Map.get(:handler)

      send(self(), {:ready_for_data, handler})
      Logger.debug(fn ->
        """
        -- Absinthe Phoenix Reply --
        #{inspect(reply)}
        ----------------------------
        """
      end)

      if reply != :noreply do
        {:reply, reply, socket}
      else
        {:noreply, socket}
      end
    else
      _ -> {:reply, {:error, %{error: "Could not parse variables as map"}}, socket}
    end
  end

  def handle_in("unsubscribe", %{"subscriptionId" => doc_id}, socket) do
    pubsub =
      socket.assigns
      |> Map.get(:absinthe, %{})
      |> Map.get(:opts, [])
      |> Keyword.get(:context, %{})
      |> Map.get(:pubsub, socket.endpoint)

    Phoenix.PubSub.unsubscribe(socket.pubsub_server, doc_id)
    Absinthe.Subscription.unsubscribe(pubsub, doc_id)
    {:reply, {:ok, %{subscriptionId: doc_id}}, socket}
  end

  defp run_doc(socket, query, config, opts) do
    case run(query, config[:schema], config[:pipeline], opts) do
      {:ok, %{"subscribed" => topic}, context} ->
        %{transport_pid: transport_pid, serializer: serializer, pubsub_server: pubsub_server} =
          socket

        :ok =
          Phoenix.PubSub.subscribe(
            pubsub_server,
            topic,
            subscribe_opts(transport_pid, serializer)
          )

        socket = Absinthe.Phoenix.Socket.put_options(socket, context: context)
        {{:ok, %{subscriptionId: topic}}, socket}

      {:ok, %{data: _} = reply, context} ->
        socket = Absinthe.Phoenix.Socket.put_options(socket, context: context)
        {{:ok, reply}, socket}

      {:ok, %{errors: _} = reply, context} ->
        socket = Absinthe.Phoenix.Socket.put_options(socket, context: context)
        {{:error, reply}, socket}

      {:error, reply} ->
        {reply, socket}
    end
  end

  # Phoenix 1.8.16 moved channels to `Phoenix.PubSub.Sender` and no longer
  # handles `{:fastlane, ...}` metadata, so use the sender when it exists.
  if Code.ensure_loaded?(Phoenix.Channel.Server) and
       function_exported?(Phoenix.Channel.Server, :send, 4) do
    defp subscribe_opts(transport_pid, serializer) do
      [sender: {Phoenix.Channel.Server, {transport_pid, serializer, []}}]
    end
  else
    defp subscribe_opts(transport_pid, serializer) do
      [metadata: {:fastlane, transport_pid, serializer, []}]
    end
  end

  defp run(document, schema, pipeline, options) do
    {module, fun} = pipeline

    case Absinthe.Pipeline.run(document, apply(module, fun, [schema, options])) do
      {:ok, %{result: result, execution: res}, _phases} ->
        {:ok, result, res.context}

      {:error, msg, _phases} ->
        {:error, msg}
    end
  end

  defp extract_variables(payload) do
    case Map.get(payload, "variables", %{}) do
      nil -> %{}
      map -> map
    end
  end

  @doc false
  def default_pipeline(schema, options) do
    schema
    |> Absinthe.Pipeline.for_document(options)
  end

  def handle_info(
        :after_join,
        socket = %{assigns: %{__absinthe_presence_config__: presence_config}}
      )
      when is_map(presence_config) do
    Presence.track(socket)
    push(socket, "presence_state", Presence.list(socket))
    {:noreply, socket}
  end

  ## This handler is used to tell our handler it can send its data
  def handle_info({:ready_for_data, handler}, socket) when is_pid(handler) do
    send(handler, :send_updates)
    {:noreply, socket}
  end

  def handle_info(:gc, socket) do
    :erlang.garbage_collect()
    :erlang.garbage_collect(socket.transport_pid)
    Process.send_after(self(), :gc, socket.assigns.absinthe.gc_interval)
    {:noreply, socket}
  end

  # Subscription data normally bypasses the channel and goes straight to the
  # transport. If it does reach the channel, push it rather than drop it.
  def handle_info(%Phoenix.Socket.Broadcast{event: "subscription:data"} = broadcast, socket) do
    send(socket.transport_pid, socket.serializer.fastlane!(broadcast))
    {:noreply, socket}
  end

  def handle_info(_, socket) do
    {:noreply, socket}
  end
end
