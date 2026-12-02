class CreateContactInquiries < ActiveRecord::Migration[8.1]
  def change
    create_table :contact_inquiries do |t|
      t.integer :inquirer_type, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone
      t.string :company_name
      t.text :message, null: false

      t.timestamps
    end

    add_index :contact_inquiries, :created_at
  end
end
