class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :payable,        polymorphic: true, null: false
      t.references :payment_term,   foreign_key: true, null: true
      t.decimal    :amount,         precision: 10, scale: 2, null: false
      t.date       :paid_at,        null: false
      t.string     :payment_method
      t.string     :paid_by
      t.string     :reference
      t.text       :notes

      t.timestamps
    end

    add_index :payments, [ :payable_type, :payable_id, :paid_at ],
              name: "index_payments_on_payable_and_paid_at"
  end
end
