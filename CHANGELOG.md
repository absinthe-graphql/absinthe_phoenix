# Changelog

## [2.1.1](https://github.com/absinthe-graphql/absinthe_phoenix/compare/v2.1.0...v2.1.1) (2026-12-07)


### Bug Fixes

* do not parse over-long strings in the default Int cast_param/3 ([GHSA-9w87-6r8j-8xhq](https://github.com/absinthe-graphql/absinthe_phoenix/security/advisories/GHSA-9w87-6r8j-8xhq)) ([6d52b64](https://github.com/absinthe-graphql/absinthe_phoenix/commit/6d52b642b9fb54112139c23b93cbd124969b342c))
* send controller action pipeline errors as text/plain and run Sobelow in CI ([#119](https://github.com/absinthe-graphql/absinthe_phoenix/issues/119)) ([17cc0c3](https://github.com/absinthe-graphql/absinthe_phoenix/commit/17cc0c32117060e9b47ed7e007fb48fad6a104e5))

## [2.1.0](https://github.com/absinthe-graphql/absinthe_phoenix/compare/v2.0.6...v2.1.0) (2026-11-30)


### Features

* require Elixir 1.17 or later (drops support for Elixir 1.15 and 1.16) ([29284b3](https://github.com/absinthe-graphql/absinthe_phoenix/commit/29284b3ed99e9375d77d1bb110fe8ffb08c54bbb))


### Miscellaneous Chores

* release 2.1.0 ([b93aabd](https://github.com/absinthe-graphql/absinthe_phoenix/commit/b93aabdcfba4bad6e5f1a0ac1a32b32244eef26d))

## [2.0.6](https://github.com/absinthe-graphql/absinthe_phoenix/compare/v2.0.5...v2.0.6) (2026-10-26)

### Bug Fixes

* Deliver subscription pushes on Phoenix 1.8.16, which no longer handles fastlane subscription metadata ([#114](https://github.com/absinthe-graphql/absinthe_phoenix/pull/114)), closes [#113](https://github.com/absinthe-graphql/absinthe_phoenix/issues/113)

## [2.0.5](https://github.com/absinthe-graphql/absinthe_phoenix/compare/v2.0.4...v2.0.5) (2026-05-05)

* Support Decimal 3.0

## [2.0.4](https://github.com/absinthe-graphql/absinthe_phoenix/compare/v2.0.3...v2.0.4) (2025-12-03)

### Bug Fixes

* Add GC to transport process ([404bb20](https://github.com/absinthe-graphql/absinthe_phoenix/commit/404bb2025b407bb2bda5d355167ebd2cc6b637a3))
* Adds the option to periodically garbage collect the channel process ([1518b46](https://github.com/absinthe-graphql/absinthe_phoenix/commit/1518b46fa5658e163351f312c501d8e7cb6a9b2f))
* Fix assign key ([cdf3498](https://github.com/absinthe-graphql/absinthe_phoenix/commit/cdf34983e429eeb5c1d5372a33cf683323fba24b))
* support elixir 1.19 and otp 28 ([382e3fa](https://github.com/absinthe-graphql/absinthe_phoenix/commit/382e3fadbe208e46dc47d9ea455350219dc45f44))
* support elixir 1.19 and otp 28 ([c2bba06](https://github.com/absinthe-graphql/absinthe_phoenix/commit/c2bba061fb4d37008b337dcd0afd79807484c3d9))

## v2.0.3 - 2024-04-02

- Add official support for Elixir 1.15 and OTP 26
- Drop support for Elixir 1.10
- Add support for `phoenix_html` 4.0
- Add `:gc_interval` option to periodically run `:erlang.garbage_collect`, which can help with memory bloat (see [PR](https://github.com/absinthe-graphql/absinthe_phoenix/pull/100))

## v2.0.2 - 2021-09-01

- Add support for `phoenix_html` 3.0

## v2.0.1 - 2021-02-09

- Add support for `decimal` 2.0
- Relax version requirement for Absinthe

## v2.0.0 - 2020-05-14

- Phoenix.PubSub 2.0 support

## v1.5.0 - 2020-05-14

- Absinthe 1.5 support

## v1.4.4 - 2019-05-04

- Remove unintentional poison dependency

## v1.4.2 - 2018-01-22

- Add `variables/1` function to make it easy to get the original parameters

## v1.4.1 - 2018-01-21

- Deprecate `Absinthe.Phoenix.Socket.put_opts/2` in favor of `Absinthe.Phoenix.Socket.put_options/2` for consistency with Absinthe.Plug

## v1.4.0 - 2017-11-13

- First real release.
