## Changes between 2.10.0 and 2.11.0 (unreleased)

### Short Values at the End of Tables and Arrays Are Decoded

Previously `true`, `false`, `nil` and other values shorter than 4 bytes were dropped
at the end of an array, and `nil` at the end of a table.


### 32-bit Floats Use Network Byte Order

`Float32Bit` values were encoded and decoded in native byte order.

GitHub issue: [#97](https://github.com/ruby-amqp/amq-protocol/pull/97)


### Decimals Are Encoded Without Losing Digits

`BigDecimal("123.45")` was sent as `123`, and negative decimals as large positive integers.

Decimals that cannot be represented in AMQP 0-9-1 (a signed 32-bit integer and up to
255 decimal places) now raise an `ArgumentError` instead of being silently truncated.

GitHub issue: [#94](https://github.com/ruby-amqp/amq-protocol/pull/94)


### A URI Query Parameter No Longer Resets the Others to Zero

`amqp://rabbitmq?channel_max=64` also set `heartbeat` and `connection_timeout` to `0`.
Parameters missing from the URI are now left unset, so clients apply their own defaults.

GitHub issue: [#93](https://github.com/ruby-amqp/amq-protocol/pull/93)


### Arrays With Symbols, Decimals and 32-bit Floats Are Encoded Correctly

The array length did not account for these values, and RabbitMQ closed the connection.

GitHub issue: [#95](https://github.com/ruby-amqp/amq-protocol/pull/95)


### Non-ASCII Strings Are Encoded Regardless of Their Position

Non-ASCII table keys, queue names, routing keys and message properties could fail with an
`Encoding::CompatibilityError`, depending on the bytes that preceded them.

GitHub issue: [#96](https://github.com/ruby-amqp/amq-protocol/pull/96)


### Symbol Table Values Are Encoded on Ruby 4.x

Symbol values in tables (headers, optional arguments) failed with a `FrozenError` on Ruby `4.x`.


### 32-bit Integers in Tables Are Decoded as Signed

`I` is a signed 32-bit integer in AMQP 0-9-1 and RabbitMQ, and now in `amq-protocol`.
Decimals are decoded as signed, too.

GitHub issue: [#98](https://github.com/ruby-amqp/amq-protocol/pull/98)


### 8-bit Integers in Tables Are Decoded as Signed

`b` is a signed 8-bit integer in AMQP 0-9-1 and RabbitMQ ([errata](https://www.rabbitmq.com/amqp-0-9-1-errata#section_3)),
now `amq-protocol` finally follows suit.


### `AMQ::IntAllocator` Fixes

An exhausted allocator whose range size is a multiple of 64 raised an `IndexError`
instead of returning `-1`.

GitHub issue: [#99](https://github.com/ruby-amqp/amq-protocol/pull/99)


### Message Bodies Are No Longer Modified During Framing

A frozen non-binary body larger than `frame_max` failed with a `FrozenError`, and other
such bodies had their encoding changed to binary. A `frame_max` of `0` now means "no limit",
as the spec says.

Reported by @marco8154.

GitHub issues: [#100](https://github.com/ruby-amqp/amq-protocol/pull/100), [#101](https://github.com/ruby-amqp/amq-protocol/pull/101)


## Changes between 2.9.0 and 2.10.0 (Nov 2, 2026)

### TLS Peer Verification Is No Longer Disabled by Default

An `amqps://` URI without `?verify=` no longer disables peer verification,
so clients such as Bunny apply their own default (`verify_peer: true` in Bunny's case).
Use `?verify=false` to opt out.

Brokers with self-signed or private-CA certificates now need `?cacertfile=`
in the URI.

Reported by Matthew Mongeau (Ruby Central).

GitHub advisory: [GHSA-499w-x7r4-fw7p](https://github.com/ruby-amqp/amq-protocol/security/advisories/GHSA-499w-x7r4-fw7p)


## Changes between 2.8.0 and 2.9.0 (Aug 26, 2026)

### amq-protocol Now Requires Ruby 3.2

Ruby 3.0 and 3.1 are end of life. The URI parser now uses
`URI.decode_uri_component`, which Ruby 3.2 provides.


### URI Components Are Percent-Decoded, Not Form-Decoded

`AMQ::URI.parse` decoded the username, password and virtual host with
`CGI.unescape`, so a password such as `pa+ss` was parsed as `pa ss` and failed
to authenticate. They are now percent-decoded; use `%20` where a `+` used to
mean a space.

Contributed by @eglitobias.

GitHub issue: [#89](https://github.com/ruby-amqp/amq-protocol/pull/89)


## Changes between 2.7.0 and 2.8.0 (Apr 25, 2026)

### Performance Improvements in Frame Decoding and Encoding

Replacing `x == nil` with `x.nil?` in the frame layer hot path yields a
consistent **+15–18% throughput improvement** in `Frame.decode_header`
(called on every received frame) and **+12–14%** in `HeartbeatFrame.encode`,
across Ruby 3.3, 3.4, and 4.0.

See benchmarks/BENCHMARKS.md for instructions on how to reproduce these numbers on your machine.

Contributed by @eglitobias.

GitHub issue: [#86](https://github.com/ruby-amqp/amq-protocol/pull/86)


## Changes between 2.6.0 and 2.7.0 (Mar 31, 2026)

### Channel.Close Predicates Now Return True Boolean

And not just truthy values (values that are not `nil` or `false`).


## Changes between 2.5.1 and 2.6.0 (Mar 30, 2026)

### Channel.Close Predicate Methods

`Channel::Close` now provides predicate methods for identifying common
channel closure reasons by reply code and text:

 * `#delivery_ack_timeout?`: consumer [delivery acknowledgement timeout](https://www.rabbitmq.com/docs/consumers#acknowledgement-timeout)
 * `#unknown_delivery_tag?`: unknown delivery tag (e.g. [double ack](https://www.rabbitmq.com/docs/channels#error-handling))
 * `#message_too_large?`: message exceeded the configured max size


## Changes between 2.5.0 and 2.5.1 (Jan 19, 2026)

### Windows Installation Fixes

`2.4.0` and `2.5.0` versions unintentionally included files that were
symlinks, which caused installation on Windows to fail.


## Changes between 2.4.0 and 2.5.0 (Dec 31, 2025)

### Additional Consumer Hot Path Optimizations

A few more decode method optimizations for consumer delivery code paths.


## Changes between 2.3.4 and 2.4.0 (Dec 30, 2025)

### Performance Improvements

Optimized encoding and decoding hot paths:

 * Built-in `Q>`/`q>` packing/unpacking directives are 6-7x faster than the original implementation (that originally targeted Ruby 1.8.x)
 * Switched to `unpack1` instead of `unpack().first` throughout
 * Use `byteslice` instead of `slice` for binary string operations
 * Use `getbyte` for single byte access (4x faster than alternatives)
 * Adopted the `frozen_string_literal` pragma

The improvements on Ruby 3.4 are very meaningful:

 * `AMQ::Pack.pack_uint64_big_endian`: about 6.6x faster
 * `AMQ::Pack.unpack_uint64_big_endian`: about 7.2x faster
 * `Basic.Deliver.decode`: about 1.7x faster
 * `Basic.Ack/Nack/Reject.encode`: about 2.5x faster


## Changes between 2.3.3 and 2.3.4 (May 12, 2025)

### (Forward) Compatibility with Ruby 3.5

Contributed by @Earlopain.

GitHub issue: [#80](https://github.com/ruby-amqp/amq-protocol/pull/80)


## Changes between 2.3.2 and 2.3.3 (February 17, 2025)

### Improved Compatibility with Ruby 3.4

Contributed by @BenTalagan.

GitHub issue: [#79](https://github.com/ruby-amqp/amq-protocol/pull/79)

### Support Binary-Encoded Frozen Strings for Payloads

Contributed by @djrodgerspryor.

GitHub issue: [#78](https://github.com/ruby-amqp/amq-protocol/pull/78)


## Changes between 2.3.1 and 2.3.2 (July 10th, 2020)

### Safer Encoding Handling When Serialising Message Properties and Headers

Contributed by @bbascarevic-tti.

GitHub issue: [ruby-amqp/amq-protocol#76](https://github.com/ruby-amqp/amq-protocol/issues/76)


## Changes between 2.3.0 and 2.3.1 (April 8th, 2020)

### Support for connection.update-secret

Used together with the `rabbitmq-auth-backend-oauth2` plugin.

### Squashed a gemspec Warning

GitHub issue: [ruby-amqp/amq-protocol#75](https://github.com/ruby-amqp/amq-protocol/issues/75).



## Changes between 2.2.0 and 2.3.0 (Jan 8th, 2018)

### Support for Additional URI Query Parameters

GitHub issue: [#67](https://github.com/ruby-amqp/amq-protocol/issues/67), [#68](https://github.com/ruby-amqp/amq-protocol/issues/68), [#69](https://github.com/ruby-amqp/amq-protocol/issues/69).

Contributed by Andrew Babichev.




## Changes between 2.1.0 and 2.2.0 (May 11th, 2017)

### Timestamps are Encoded as 64-bit Unsigned Integers

This is a potentially **breaking change**. It is recommended that
all applications that use this gem and pass date/time values in message
properties or headers are upgraded at the same time.

GitHub issue: [#64](https://github.com/ruby-amqp/amq-protocol/issues/64).

Contributed by Carl Hoerberg.



## Changes between 2.0.0 and 2.1.0 (January 28th, 2017)

### Ruby Warnings Squashed

Contributed by Akira Matsuda.

GitHub issue: [#62](https://github.com/ruby-amqp/amq-protocol/pull/62)

### Byte Array Decoding

Byte array values in types now can be
decoded (to the extent Ruby type system
permits) by this library.

GitHub issue: [#58](https://github.com/ruby-amqp/amq-protocol/issues/58)



## Changes between 1.9.x and 2.0.0

2.0.0 has **breaking changes** in header encoding.

### Signed Integer Encoding in Headers

Integer values in headers are now encoded as signed 64-bit
(was unsigned 32-bit previously, unintentionally).

This is a breaking change: consuming messages with integers in headers
published with older versions of this library will break!

### Signed 16 Bit Integer Decoding

Signed 16 bit integers are now decoded correctly.

### Signed 8 Bit Integer Decoding

Signed 8 bit integers are now decoded correctly.

Contributed by Benjamin Conlan.



## Changes between 1.8.0 and 1.9.0

### Performance Improvements in AMQ::BitSet

`AMQ::BitSet#next_clear_bit` is now drastically more efficient
(down from 6 minutes for 10,000 iterations to 4 seconds for 65,536 iterations).

Contributed by Doug Rohrer, Dave Anderson, and Jason Voegele from
[Neo](http://www.neo.com).


## Changes between 1.7.0 and 1.8.0

### Body Framing Fix

Messages exactly 128 Kb in size are now framed correctly.

Contributed by Nicolas Viennot.


## Changes between 1.6.0 and 1.7.0

### connection.blocked Support

`connection.blocked` AMQP 0.9.1 extension is now supported
(should be available as of RabbitMQ 3.2).


## Changes between 1.0.0 and 1.1.0

### Performance Enhancements

Encoding of large payloads is now done more efficiently.

Contributed by Greg Brockman.


## Changes between 1.0.0.pre6 and 1.0.0.pre7

### AMQ::Settings

`AMQ::Settings` extracts settings merging logic and AMQP/AMQPS URI parsing from `amq-client`.
Parsing follows the same convention amqp gem and RabbitMQ Java client follow.

Examples:

``` ruby
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com")            # => vhost is nil, so default (/) will be used
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com/")           # => vhost is an empty string
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com/%2Fvault")   # => vhost is /vault
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com/production") # => vhost is production
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com/a.b.c")      # => vhost is a.b.c
AMQ::Settings.parse_amqp_url("amqp://dev.rabbitmq.com/foo/bar")    # => ArgumentError
```


### AMQ::Protocol::TLS_PORT

`AMQ::Protocol::TLS_PORT` is a new constant that contains default AMQPS 0.9.1 port,
5671.
