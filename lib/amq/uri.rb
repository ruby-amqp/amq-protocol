# encoding: utf-8

require "uri"

module AMQ
  class URI
    # @private
    AMQP_DEFAULT_PORTS = {
      "amqp" => 5672,
      "amqps" => 5671
    }.freeze

    private_constant :AMQP_DEFAULT_PORTS

    DEFAULTS = {
      heartbeat: nil,
      connection_timeout: nil,
      channel_max: nil,
      auth_mechanism: [],
      verify: nil,
      fail_if_no_peer_cert: nil,
      cacertfile: nil,
      certfile: nil,
      keyfile: nil
    }.freeze

    def self.parse(connection_string)
      uri = ::URI.parse(connection_string)
      unless %w{amqp amqps}.include?(uri.scheme)
        raise ArgumentError, "Connection URI must use amqp or amqps schema (example: amqp://bus.megacorp.internal:5766), learn more at http://bit.ly/ks8MXK"
      end

      opts = DEFAULTS.dup

      opts[:scheme] = uri.scheme
      opts[:user]   = ::URI.decode_uri_component(uri.user) if uri.user
      opts[:pass]   = ::URI.decode_uri_component(uri.password) if uri.password
      opts[:host]   = uri.host if uri.host and uri.host != ""
      opts[:port]   = uri.port || AMQP_DEFAULT_PORTS[uri.scheme]
      opts[:ssl]    = uri.scheme.to_s.downcase =~ /amqps/i # TODO: rename to tls
      if uri.path =~ %r{^/(.*)}
        if $1.index('/')
          raise ArgumentError, "#{uri} has multiple-segment path; please percent-encode any slashes in the vhost name (e.g. /production => %2Fproduction). Learn more at http://bit.ly/amqp-gem-and-connection-uris"
        end
        opts[:vhost] = ::URI.decode_uri_component($1)
      end

      if uri.query
        query_params = Hash.new { |hash, key| hash[key] = [] }
        ::URI.decode_www_form(uri.query).each do |key, value|
          query_params[key] << value
        end
        query_params.each do |key, value|
          query_params[key] = value.one? ? value.first : value
        end
        query_params.default = nil

        # absent means "not specified" so that clients can apply their own defaults
        %w(heartbeat connection_timeout channel_max).each do |option|
          opts[option.to_sym] = query_params[option].to_i if query_params.key?(option)
        end
        opts[:auth_mechanism] = query_params["auth_mechanism"] if query_params.key?("auth_mechanism")

        %w(cacertfile certfile keyfile).each do |tls_option|
          if query_params[tls_option] && uri.scheme == "amqp"
            raise ArgumentError, "The option '#{tls_option}' can only be used in URIs that use amqps schema"
          else
            opts[tls_option.to_sym] = query_params[tls_option]
          end
        end

        %w(verify fail_if_no_peer_cert).each do |tls_option|
          # absent means "not specified" so that clients can apply their own (secure) defaults
          next if query_params[tls_option].nil?

          if uri.scheme == "amqp"
            raise ArgumentError, "The option '#{tls_option}' can only be used in URIs that use amqps schema"
          end
          opts[tls_option.to_sym] = as_boolean(query_params[tls_option])
        end
      end

      opts
    end

    def self.parse_amqp_url(s)
      parse(s)
    end

    #
    # Implementation
    #

    # Normalizes values returned by URI.decode_www_form.
    # @private
    def self.as_boolean(val)
      case val
      when true    then true
      when false   then false
      when 1       then true
      when 0       then false
      when "true"  then true
      when "false" then false
      else
        !!val
      end
    end

    private_class_method :as_boolean
  end
end
