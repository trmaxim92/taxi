class RegistrationsController < ApplicationController
  def go
    city = City.find_by(id: params[:city_id]) || City.find_by(slug: params[:city])
    courier_type = CourierType.find_by(id: params[:courier_type_id]) || CourierType.find_by(slug: params[:courier_type])
    link = ReferralResolver.new(city: city, courier_type: courier_type).call

    unless link&.trusted_url?
      redirect_to root_path, alert: "Сейчас доступна только заявка на подключение." and return
    end

    if duplicate_click?(link)
      redirect_to link.url, allow_other_host: true, status: :found and return
    end

    ReferralClick.create!(
      referral_link: link,
      city: city,
      courier_type: courier_type,
      clicked_at: Time.current,
      **attribution_attrs.slice(
        :landing_page, :referrer, :utm_source, :utm_medium, :utm_campaign, :utm_content, :utm_term, :session_identifier
      )
    )

    session[:last_referral_click_at] = Time.current.to_i
    session[:last_referral_link_id] = link.id

    redirect_to link.url, allow_other_host: true, status: :found
  end

  def create
    if attempt_rate_limited?
      return render_registration_error(
        [ "Слишком много попыток регистрации. Подождите минуту и попробуйте снова." ],
        :too_many_requests
      )
    end

    @registration = DriverRegistration.new(registration_params)
    @registration.ip_address = request.remote_ip
    @registration.user_agent = request.user_agent

    unless @registration.valid?
      return render_registration_error(human_errors(@registration), :unprocessable_entity)
    end

    @registration.save!
    session[:last_registration_attempt_at] = Time.current.to_i

    client = FleetApi::Client.new(@registration)
    result = client.create_driver_profile

    @registration.update!(
      status: :created,
      contractor_profile_id: result[:profile_id],
      request_payload: result[:request],
      response_payload: result[:response],
      error_message: nil
    )

    respond_to do |format|
      format.json { render json: { ok: true, profile_id: result[:profile_id] } }
      format.html { redirect_to root_path, notice: "Профиль создан. Инструкция — на экране регистрации." }
    end
  rescue FleetApi::Error => e
    persist_fleet_error(e, client)
    status = e.is_a?(FleetApi::ConfigurationError) ? :service_unavailable : :unprocessable_entity
    render_registration_error([ FleetApi::ErrorTranslator.call(e) ], status)
  end

  private

  def registration_params
    params.require(:driver_registration).permit(
      :employment_type, :full_name, :phone, :city_name, :email,
      :tax_system, :inn, :address, :consent,
      :license_number, :license_issue_date, :license_expiry_date, :driving_experience_since
    )
  end

  def human_errors(record)
    record.errors.map do |error|
      case error.attribute
      when :full_name
        "ФИО: #{error.message.downcase}"
      when :city_name
        "Город: укажите город."
      when :phone
        "Телефон: #{error.message.downcase}"
      when :employment_type
        "Выберите тип сотрудничества."
      when :consent
        error.message
      when :license_number, :license_issue_date, :license_expiry_date, :driving_experience_since
        "Водительское удостоверение: #{error.message.downcase}"
      when :tax_system, :inn, :address
        "Для ИП: #{error.message.downcase}"
      else
        error.full_message
      end
    end.uniq
  end

  def persist_fleet_error(error, client)
    return unless @registration&.persisted?

    request_payload = begin
      client ? client.payload : {}
    rescue StandardError
      {}
    end

    @registration.update_columns(
      status: "failed",
      error_message: error.message,
      request_payload: request_payload.presence || @registration.request_payload,
      response_payload: error.payload.presence || @registration.response_payload
    )
  end

  def render_registration_error(errors, status)
    errors = Array(errors)

    respond_to do |format|
      format.json { render json: { ok: false, errors: errors }, status: status }
      format.html { redirect_to root_path, alert: errors.to_sentence }
    end
  end

  def attempt_rate_limited?
    last_at = session[:last_registration_attempt_at].to_i
    last_at.positive? && last_at > 15.seconds.ago.to_i
  end

  def duplicate_click?(link)
    session[:last_referral_link_id].to_i == link.id &&
      session[:last_referral_click_at].to_i > 30.seconds.ago.to_i
  end
end
