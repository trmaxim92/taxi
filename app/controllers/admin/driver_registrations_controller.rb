module Admin
  class DriverRegistrationsController < BaseController
    before_action :set_registration, only: %i[show reprocess]

    def index
      authorize DriverRegistration
      @registrations = DriverRegistration.order(created_at: :desc)
      @registrations = @registrations.where(status: params[:status]) if params[:status].present?
      if params[:q].present?
        @registrations = @registrations.where(
          "phone ILIKE :q OR full_name ILIKE :q OR city_name ILIKE :q",
          q: "%#{params[:q]}%"
        )
      end
    end

    def show
      authorize @registration
    end

    def reprocess
      authorize @registration

      if @registration.created?
        redirect_to admin_driver_registration_path(@registration), alert: "Профиль уже создан" and return
      end

      client = FleetApi::Client.new(@registration)
      result = client.create_driver_profile

      @registration.update!(
        status: :created,
        contractor_profile_id: result[:profile_id],
        request_payload: result[:request],
        response_payload: result[:response],
        error_message: nil
      )

      redirect_to admin_driver_registration_path(@registration), notice: "Профиль создан в Яндекс Такси"
    rescue FleetApi::Error => e
      @registration.update_columns(
        status: "failed",
        error_message: e.message,
        response_payload: e.payload.presence || @registration.response_payload
      )
      redirect_to admin_driver_registration_path(@registration), alert: FleetApi::ErrorTranslator.call(e)
    end

    private

    def set_registration
      @registration = DriverRegistration.find(params[:id])
    end
  end
end
