# encoding: binary
# frozen_string_literal: true

require "amq/protocol/type_constants"
require "amq/protocol/float_32bit"

module AMQ
  module Protocol

    class TableValueDecoder

      #
      # Behaviors
      #

      include TypeConstants

      # Pack format strings use explicit endianness (available as of Ruby 1.9.3)
      PACK_UINT32_BE   = 'N'.freeze
      PACK_UINT16_BE   = 'n'.freeze
      PACK_INT32_BE    = 'l>'.freeze
      PACK_INT64_BE    = 'q>'.freeze
      PACK_INT16_BE    = 's>'.freeze
      PACK_UINT64_BE   = 'Q>'.freeze
      PACK_FLOAT32     = 'g'.freeze
      PACK_FLOAT64     = 'G'.freeze
      PACK_UCHAR_INT32_BE = 'Cl>'.freeze

      #
      # API
      #

      def self.decode_array(data, offset)
        decode_container(data, offset, [])
      end


      def self.decode_hash(data, offset)
        decode_container(data, offset, {})
      end


      def self.decode_container(data, offset, root)
        container = root
        is_hash = root.is_a?(Hash)
        limit = root_limit = offset + 4 + data.byteslice(offset, 4).unpack1(PACK_UINT32_BE)
        offset += 4
        stack = []

        while true
          if offset >= limit
            return [root, root_limit] if stack.empty?
            offset = limit
            container, limit = stack.pop
            is_hash = container.is_a?(Hash)
            next
          end

          key, offset = Table.decode_table_key(data, offset) if is_hash
          type, offset = decode_value_type(data, offset)

          nested = type == TYPE_HASH || type == TYPE_ARRAY
          if nested
            value = type == TYPE_HASH ? {} : []
          else
            value, offset = decode_value(type, data, offset)
          end

          if is_hash
            container[key] = value
          else
            container << value
          end
          next unless nested

          stack.push([container, limit])
          container = value
          is_hash = type == TYPE_HASH
          limit = [offset + 4 + data.byteslice(offset, 4).unpack1(PACK_UINT32_BE), limit].min
          offset += 4
        end
      end
      private_class_method :decode_container


      # Decodes a value of any type except tables and arrays
      def self.decode_value(type, data, offset)
        case type
        when TYPE_STRING, TYPE_BYTE_ARRAY then decode_string(data, offset)
        when TYPE_INTEGER        then decode_integer(data, offset)
        when TYPE_SIGNED_64BIT, TYPE_SIGNED_64BIT_0_9_1 then decode_long(data, offset)
        when TYPE_SIGNED_16BIT   then decode_short(data, offset)
        when TYPE_BYTE           then decode_byte(data, offset)
        when TYPE_BOOLEAN        then decode_boolean(data, offset)
        when TYPE_DECIMAL        then decode_big_decimal(data, offset)
        when TYPE_TIME           then decode_time(data, offset)
        when TYPE_32BIT_FLOAT    then decode_32bit_float(data, offset)
        when TYPE_64BIT_FLOAT    then decode_64bit_float(data, offset)
        when TYPE_VOID           then [nil, offset]
        when TYPE_UNSIGNED_8BIT  then [data.getbyte(offset), offset + 1]
        when TYPE_UNSIGNED_16BIT then [data.byteslice(offset, 2).unpack1(PACK_UINT16_BE), offset + 2]
        when TYPE_UNSIGNED_32BIT then [data.byteslice(offset, 4).unpack1(PACK_UINT32_BE), offset + 4]
        else
          raise ArgumentError, "Not a valid type: #{type.inspect}"
        end
      end


      def self.decode_string(data, offset)
        length = data.byteslice(offset, 4).unpack1(PACK_UINT32_BE)
        offset += 4
        v = data.byteslice(offset, length)
        offset += length

        [v, offset]
      end


      def self.decode_integer(data, offset)
        v = data.byteslice(offset, 4).unpack1(PACK_INT32_BE)
        offset += 4

        [v, offset]
      end


      def self.decode_long(data, offset)
        v = data.byteslice(offset, 8).unpack1(PACK_INT64_BE)
        offset += 8
        [v, offset]
      end


      def self.decode_big_decimal(data, offset)
        decimals, raw = data.byteslice(offset, 5).unpack(PACK_UCHAR_INT32_BE)
        offset += 5
        v = BigDecimal(raw.to_s) * (BigDecimal(TEN) ** -decimals)

        [v, offset]
      end


      def self.decode_time(data, offset)
        timestamp = data.byteslice(offset, 8).unpack1(PACK_UINT64_BE)
        v = Time.at(timestamp)
        offset += 8

        [v, offset]
      end


      def self.decode_boolean(data, offset)
        byte = data.getbyte(offset)
        offset += 1
        [(byte == 1), offset]
      end


      def self.decode_32bit_float(data, offset)
        v = data.byteslice(offset, 4).unpack1(PACK_FLOAT32)
        offset += 4

        [v, offset]
      end


      def self.decode_64bit_float(data, offset)
        v = data.byteslice(offset, 8).unpack1(PACK_FLOAT64)
        offset += 8

        [v, offset]
      end


      def self.decode_value_type(data, offset)
        [data.byteslice(offset, 1), offset + 1]
      end



      # Decodes/Converts a byte value from the data at the provided offset.
      #
      # @param [String] data - Binary data string
      # @param [Integer] offset - The offset from which to read the byte
      # @return [Array] - The Integer value and new offset pair
      def self.decode_byte(data, offset)
        byte = data.getbyte(offset)
        [byte > 127 ? byte - 256 : byte, offset + 1]
      end


      def self.decode_short(data, offset)
        v = data.byteslice(offset, 2).unpack1(PACK_INT16_BE)
        offset += 2
        [v, offset]
      end
    end # TableValueDecoder
  end # Protocol
end # AMQ
