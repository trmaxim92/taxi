module FleetApi
  class Error < StandardError
    attr_reader :http_status, :code, :payload

    def initialize(message, http_status: nil, code: nil, payload: nil)
      super(message)
      @http_status = http_status
      @code = code
      @payload = payload
    end
  end

  class ConfigurationError < Error; end
end
