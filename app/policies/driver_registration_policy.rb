class DriverRegistrationPolicy < ApplicationPolicy
  def index?
    leads_access?
  end

  def show?
    leads_access?
  end

  def reprocess?
    leads_access?
  end
end
