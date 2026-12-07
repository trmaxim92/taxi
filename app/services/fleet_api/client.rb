require "digest"
require "json"
require "net/http"
require "uri"

module FleetApi
  # Клиент Yandex Fleet API.
  # Документация: https://fleet.yandex.ru/docs/api/ru/all-resources
  class Client
    DEFAULT_BASE_URL = "https://fleet-api.taxi.yandex.net".freeze
    CREATE_PROFILE_PATH = "/v1/parks/contractors/profile".freeze
    OPEN_TIMEOUT = 10
    READ_TIMEOUT = 25
    VAT_OPTIONS = %w[0 5 7 22].freeze

    def initialize(registration)
      @registration = registration
    end

    def configured?
      api_key.present? && client_id.present? && park_id.present?
    end

    def create_driver_profile
      raise ConfigurationError, "Не настроены ключи Yandex Fleet" unless configured?
      raise ConfigurationError, "Не задан work rule для парка" if work_rule_id.blank?

      body = payload
      response = post(CREATE_PROFILE_PATH, body)
      data = parse_json(response.body)

      unless response.is_a?(Net::HTTPSuccess)
        raise Error.new(
          data["message"].presence || "Ошибка Fleet API (#{response.code})",
          http_status: response.code.to_i,
          code: data["code"],
          payload: data
        )
      end

      profile_id = data["contractor_profile_id"].presence
      if profile_id.blank?
        raise Error.new("Fleet API не вернул идентификатор профиля", http_status: 200, payload: data)
      end

      { profile_id: profile_id, request: body, response: data }
    rescue Net::OpenTimeout, Net::ReadTimeout
      raise Error, "Сервис Яндекс не ответил вовремя"
    rescue SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH => e
      raise Error, "Нет связи с сервисом Яндекс: #{e.class}"
    end

    def payload
      {
        "contractor" => contractor_payload,
        "profession" => "taxi/driver",
        "employment" => employment_payload
      }
    end

    private

    attr_reader :registration

    def contractor_payload
      contractor = {
        "person" => person_payload,
        "profile" => {
          "hire_date" => Date.current.iso8601,
          "comment" => "Город: #{registration.city_name}"
        },
        "order_provider" => { "platform" => true, "partner" => true }
      }

      account = account_payload
      contractor["account"] = account if account.present?
      contractor
    end

    def person_payload
      parts = registration.name_parts
      person = {
        "full_name" => {
          "first_name" => parts[:first_name],
          "last_name" => parts[:last_name],
          "middle_name" => parts[:middle_name]
        }.compact_blank,
        "contact_info" => { "phone" => registration.phone },
        "driver_license" => {
          "country" => "rus",
          "number" => registration.license_number,
          "issue_date" => registration.license_issue_date.iso8601,
          "expiry_date" => registration.license_expiry_date.iso8601
        },
        "driver_license_experience" => {
          "total_since_date" => registration.driving_experience_since.iso8601
        }
      }

      if registration.individual_entrepreneur?
        person["tax_identification_number"] = registration.inn
        person["id_doc"] = { "address" => registration.address }
        person["value_added_tax"] = vat
      end

      person
    end

    def employment_payload
      case registration.employment_type
      when "selfemployed"
        { "type" => "selfemployed", "phone" => registration.phone }
      when "individual_entrepreneur"
        { "type" => "individual_entrepreneur", "tax_system" => registration.tax_system.presence || "USN" }
      else
        { "type" => "park_employee" }
      end
    end

    def account_payload
      block_orders = raw_setting("fleet_block_orders_on_balance_below_limit")

      {
        "work_rule_id" => work_rule_id,
        "balance_limit" => setting("fleet_balance_limit").presence || "0",
        "block_orders_on_balance_below_limit" =>
          block_orders.nil? || block_orders.to_s.strip.empty? ? true : ActiveModel::Type::Boolean.new.cast(block_orders)
      }
    end

    def vat
      value = setting("fleet_default_vat").to_s
      VAT_OPTIONS.include?(value) ? value : "0"
    end

    def post(path, body)
      endpoint = uri(path)
      http = Net::HTTP.new(endpoint.host, endpoint.port)
      http.use_ssl = endpoint.scheme == "https"
      http.open_timeout = OPEN_TIMEOUT
      http.read_timeout = READ_TIMEOUT

      request = Net::HTTP::Post.new(endpoint.request_uri, headers)
      request.body = body.to_json
      http.request(request)
    end

    def uri(path)
      URI("#{base_url.chomp('/')}#{path}")
    end

    def headers
      {
        "Content-Type" => "application/json",
        "Accept" => "application/json",
        "X-API-Key" => api_key,
        "X-Client-ID" => client_id,
        "X-Park-ID" => park_id,
        "X-Idempotency-Token" => idempotency_token
      }
    end

    def idempotency_token
      Digest::SHA256.hexdigest("driver-registration-#{registration.id}")
    end

    def parse_json(raw)
      JSON.parse(raw.presence || "{}")
    rescue JSON::ParserError
      {}
    end

    def base_url
      setting("fleet_base_url").presence || DEFAULT_BASE_URL
    end

    def api_key
      setting("fleet_api_key")
    end

    def client_id
      setting("fleet_client_id")
    end

    def park_id
      setting("fleet_park_id")
    end

    def work_rule_id
      setting("fleet_work_rule_id")
    end

    def setting(key)
      SiteSetting.get(key).to_s.strip
    rescue StandardError
      ""
    end

    def raw_setting(key)
      SiteSetting.get(key)
    rescue StandardError
      nil
    end
  end
end
