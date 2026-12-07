module Admin
  class BaseController < ApplicationController
    layout "admin"
    before_action :authenticate_user!
    before_action :ensure_active_user!

    helper_method :admin_nav_active

    private

    def admin_nav_active(*paths)
      paths.each do |path|
        return "is-active" if current_page?(path)
        next if path == admin_root_path

        return "is-active" if request.path.start_with?("#{path}/")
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
