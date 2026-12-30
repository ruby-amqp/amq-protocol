# encoding: binary
# frozen_string_literal: true

require "amq/protocol/type_constants"
require "amq/protocol/table_value_encoder"
require "amq/protocol/table_value_decoder"

module AMQ
  module Protocol
    class Table

      #
      # Behaviors
      #

      include TypeConstants

      # Pack format string
      PACK_UINT32_BE = 'N'.freeze

      #
      # API
      #

      class InvalidTableError < StandardError
        def initialize(key, value)
          super("Invalid table value on key #{key}: #{value.inspect} (#{value.class})")
        end
      end


      def self.encode(table)
        buffer = +''

        table ||= {}

        table.each do |key, value|
          key = key.to_s
          key = key.b unless key.ascii_only?
          buffer << key.bytesize.chr << key

          case value
          when Hash
            buffer << TYPE_HASH
            buffer << self.encode(value)
          else
            buffer << TableValueEncoder.encode(value).force_encoding(buffer.encoding)
          end
        end

        [buffer.bytesize].pack(PACK_UINT32_BE) << buffer
      end




      def self.decode(data)
        TableValueDecoder.decode_hash(data, 0).first
      end


      def self.length(data)
        data.unpack1(PACK_UINT32_BE)
      end


      def self.hash_size(value)
        acc = 0
        value.each do |k, v|
          acc += (1 + k.to_s.bytesize)
          acc += TableValueEncoder.field_value_size(v)
        end

        acc
      end


      def self.decode_table_key(data, offset)
        key_length = data.getbyte(offset)
        offset += 1
        key = data.byteslice(offset, key_length)
        offset += key_length

        [key, offset]
      end



    end # Table
  end # Protocol
end # AMQ
