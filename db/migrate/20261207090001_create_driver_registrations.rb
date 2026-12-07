class CreateDriverRegistrations < ActiveRecord::Migration[8.1]
  def change
    create_table :driver_registrations do |t|
      t.string :employment_type, null: false
      t.string :full_name, null: false
      t.string :phone, null: false
      t.string :city_name, null: false
      t.references :city, foreign_key: true
      t.string :email
      t.string :tax_system
      t.string :inn
      t.text :address
      t.string :license_number
      t.date :license_issue_date
      t.date :license_expiry_date
      t.string :license_country, null: false, default: "rus"
      t.date :driving_experience_since
      t.string :status, null: false, default: "pending"
      t.string :contractor_profile_id
      t.text :error_message
      t.jsonb :request_payload, default: {}, null: false
      t.jsonb :response_payload, default: {}, null: false
      t.string :ip_address
      t.string :user_agent
      t.boolean :consent, default: false, null: false
      t.timestamps
    end

    add_index :driver_registrations, :status
    add_index :driver_registrations, :phone
    add_index :driver_registrations, :contractor_profile_id
    add_index :driver_registrations, :created_at
  end
end
