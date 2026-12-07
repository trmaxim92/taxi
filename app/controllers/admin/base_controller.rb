module Admin
  class BaseController < ApplicationController
    layout "admin"
    before_action :authenticate_user!
    before_action :ensure_active_user!

    helper_method :admin_nav_active

    private

    def admin_nav_active(*paths)
      current_path = request.path.chomp("/")

      paths.each do |path|
        normalized = path.chomp("/")
        return "is-active" if current_path == normalized
        next if normalized == admin_root_path.chomp("/")

        return "is-active" if current_path.start_with?("#{normalized}/")
      end
      nil
    end

    def ensure_active_user!
      return if current_user&.active?

      sign_out current_user
      redirect_to new_user_session_path, alert: "Аккаунт отключён"
    end
  end
end
