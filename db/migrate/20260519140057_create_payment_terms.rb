class CreatePaymentTerms < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_terms do |t|
      t.references :payable,       polymorphic: true, null: false
      t.integer :position,         null: false, default: 0
      t.string  :description
      t.integer :amount_type,      null: false, default: 0
      t.decimal :amount_value,     precision: 10, scale: 2, null: false
      t.integer :offset_value,     null: false, default: 0
      t.integer :offset_unit,      null: false, default: 0
      t.integer :offset_direction, null: false, default: 0
      t.integer :anchor,           null: false, default: 0

      t.timestamps
    end

    add_index :payment_terms, [ :payable_type, :payable_id, :position ],
              name: "index_payment_terms_on_payable_and_position"
  end
end
