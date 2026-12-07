class DriverRegistration < ApplicationRecord
  belongs_to :city, optional: true

  EMPLOYMENT_TYPES = {
    "park_employee" => "Парковый водитель",
    "selfemployed" => "Самозанятый",
    "individual_entrepreneur" => "ИП"
  }.freeze

  TAX_SYSTEMS = {
    "OSN" => "ОСН",
    "USN" => "УСН",
    "AUSN" => "АУСН",
    "OSNP" => "Патент (ОСН)",
    "USNP" => "Патент (УСН)"
  }.freeze

  enum :status, { pending: "pending", created: "created", failed: "failed" }, default: :pending

  validates :employment_type, inclusion: { in: EMPLOYMENT_TYPES.keys }
  validates :full_name, :city_name, :phone, presence: true
  validates :phone, format: { with: /\A\+7\d{10}\z/, message: "Укажите российский номер: +7 и 10 цифр" }
  validates :consent, acceptance: { message: "Подтвердите согласие на обработку персональных данных" }
  validates :license_number, :license_issue_date, :license_expiry_date, :driving_experience_since, presence: true
  validates :tax_system, presence: true, if: :individual_entrepreneur?
  validates :tax_system, inclusion: { in: TAX_SYSTEMS.keys }, allow_blank: true
  validates :inn, presence: true, if: :individual_entrepreneur?
  validates :inn, format: { with: /\A(?:\d{10}|\d{12})\z/, message: "Укажите ИНН из 10 или 12 цифр" }, allow_blank: true
  validates :address, presence: true, if: :individual_entrepreneur?

  before_validation :normalize_phone
  before_validation :normalize_name
  before_validation :normalize_license_number
  before_validation :assign_city
  validate :full_name_has_first_and_last
  validate :license_dates_valid

  def employment_label
    EMPLOYMENT_TYPES[employment_type] || employment_type
  end

  def status_label
    { "pending" => "В обработке", "created" => "Создан", "failed" => "Ошибка" }[status] || status
  end

  def individual_entrepreneur?
    employment_type == "individual_entrepreneur"
  end

  def selfemployed?
    employment_type == "selfemployed"
  end

  def park_employee?
    employment_type == "park_employee"
  end

  def name_parts
    last_name, first_name, middle_name = full_name.to_s.strip.split(/\s+/, 3)
    { first_name: first_name, last_name: last_name, middle_name: middle_name }
  end

  private

  def normalize_phone
    digits = phone.to_s.gsub(/\D/, "")
    digits = "7#{digits[1..]}" if digits.length == 11 && digits.start_with?("8")
    digits = "7#{digits}" if digits.length == 10
    self.phone = "+#{digits}" if digits.length == 11 && digits.start_with?("7")
  end

  def normalize_name
    self.full_name = full_name.to_s.squish
    self.city_name = city_name.to_s.squish
  end

  def normalize_license_number
    self.license_number = license_number.to_s.gsub(/\s+/, "").upcase.presence
  end

  def assign_city
    return if city.present? || city_name.blank?

    self.city = City.find_by("lower(name) = ?", city_name.downcase)
  end

  def full_name_has_first_and_last
    return if full_name.blank?

    parts = full_name.split(/\s+/)
    errors.add(:full_name, "Укажите фамилию и имя") if parts.size < 2
    errors.add(:full_name, "Каждое слово должно содержать минимум 2 буквы") if parts.any? { |part| part.length < 2 }
  end

  def license_dates_valid
    return if license_issue_date.blank? || license_expiry_date.blank?

    errors.add(:license_expiry_date, "Дата окончания должна быть позже даты выдачи") if license_expiry_date <= license_issue_date
    errors.add(:license_expiry_date, "Срок действия удостоверения истёк") if license_expiry_date < Date.current
    if driving_experience_since.present? && driving_experience_since > Date.current
      errors.add(:driving_experience_since, "Стаж не может начинаться в будущем")
    end
  end
end
