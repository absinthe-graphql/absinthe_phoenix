defmodule Absinthe.Phoenix.ControllerTest do
  use ExUnit.Case, async: true
  use Absinthe.Phoenix.ConnCase

  defmodule Schema do
    use Absinthe.Schema

    query do
      field :string, :string do
        arg :echo, :string
        resolve &resolve_echo/3
      end

      field :integer, :integer do
        arg :echo, :integer
        resolve &resolve_echo/3
      end

      field :list_of_integers, list_of(:integer) do
        arg :echo, list_of(:integer)
        resolve &resolve_echo/3
      end

      field :input_object_with_integers, :deep_integers do
        arg :echo, :deep_integers_input
        resolve &resolve_echo/3
      end
    end

    object :deep_integers do
      field :foo, :integer
      field :bar, :integer
      field :baz, :integer
    end

    input_object :deep_integers_input do
      field :foo, :integer
      field :bar, :integer
      field :baz, :integer
    end

    def resolve_echo(_, %{echo: echo}, _) do
      {:ok, echo}
    end
  end

  defmodule ReverseSchema do
    use Absinthe.Schema

    query do
      field :string, :string do
        arg :echo, :string
        resolve &resolve_echo/3
      end
    end

    def resolve_echo(_, %{echo: echo}, _) do
      {:ok, echo |> String.reverse()}
    end
  end

  defmodule Controller do
    use Phoenix.Controller, formats: [:json]

    use Absinthe.Phoenix.Controller,
      schema: Absinthe.Phoenix.ControllerTest.Schema,
      action: [mode: :internal]

    @graphql """
    query ($echo: String) { string(echo: $echo) }
    """
    def string(conn, %{data: data}), do: json(conn, data)

    @graphql {"""
              query ($echo: String) { string(echo: $echo) }
              """, ReverseSchema}
    def reverse_string(conn, %{data: data}), do: json(conn, data)

    @graphql """
    query ($echo: Int) { integer(echo: $echo) }
    """
    def integer(conn, %{data: data}), do: json(conn, data)

    @graphql """
    query ($echo: [Int]) { list_of_integers(echo: $echo) }
    """
    def list_of_integers(conn, %{data: data}), do: json(conn, data)

    @graphql """
    query ($echo: DeepIntegersInput) { input_object_with_integers(echo: $echo) }
    """
    def input_object_with_integers(conn, %{data: data}), do: json(conn, data)
  end

  describe "input" do
    test "string" do
      assert %{"string" => "one"} == result(Controller, :string, %{"echo" => "one"})
    end

    test "integer" do
      assert %{"integer" => 1} == result(Controller, :integer, %{"echo" => "1"})
    end

    test "list of integers" do
      assert %{"list_of_integers" => [1, 2, 3]} ==
               result(Controller, :list_of_integers, %{"echo" => ~w(1 2 3)})
    end

    test "input object with integers" do
      assert %{"input_object_with_integers" => %{"foo" => 1, "bar" => 2, "baz" => 3}} ==
               result(Controller, :input_object_with_integers, %{
                 "echo" => %{"foo" => "1", "bar" => "2", "baz" => "3"}
               })
    end
  end

  describe "integer casting" do
    test "accepts the largest valid integers" do
      assert %{"integer" => 9_007_199_254_740_991} ==
               result(Controller, :integer, %{"echo" => "9007199254740991"})

      assert %{"input_object_with_integers" => %{"foo" => -9_007_199_254_740_991}} ==
               result(Controller, :input_object_with_integers, %{
                 "echo" => %{"foo" => "-9007199254740991"}
               })
    end

    test "passes over-long digit strings through unchanged" do
      integer_type = Absinthe.Schema.lookup_type(Schema, :integer)
      long = String.duplicate("9", 100_000)

      list_type = %Absinthe.Type.List{of_type: integer_type}

      assert long == Controller.cast_param(long, integer_type, Schema)
      assert [long, 42] == Controller.cast_param([long, "42"], list_type, Schema)
    end
  end

  describe "float casting" do
    test "accepts the largest and smallest floats, also written out in full" do
      float_type = Absinthe.Schema.lookup_type(Schema, :float)
      max = 1.7976931348623157e308

      assert max == Controller.cast_param("1.7976931348623157e308", float_type, Schema)

      # 311 bytes: all 309 integer digits plus ".0"
      written_out_max = Integer.to_string(trunc(max)) <> ".0"
      assert max == Controller.cast_param(written_out_max, float_type, Schema)

      # 327 bytes: the smallest subnormal float written out in full
      written_out_min = "-0." <> String.duplicate("0", 323) <> "5"
      assert -5.0e-324 == Controller.cast_param(written_out_min, float_type, Schema)
    end

    test "passes over-long strings through unchanged" do
      float_type = Absinthe.Schema.lookup_type(Schema, :float)
      long = "0." <> String.duplicate("9", 100_000)

      assert long == Controller.cast_param(long, float_type, Schema)
    end
  end

  describe "using an alternate schema" do
    test "can be defined using a @graphql tuple" do
      assert %{"string" => "eno"} == result(Controller, :reverse_string, %{"echo" => "one"})
    end
  end

  def result(controller, name, params, verb \\ :get) do
    conn = build_conn(verb, "/", params) |> Plug.Conn.fetch_query_params()

    controller.call(conn, controller.init(name))
    |> json_response(200)
  end
end
