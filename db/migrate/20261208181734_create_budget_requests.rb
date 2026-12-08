class CreateBudgetRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :budget_requests do |t|
      t.references :budget, null: false, foreign_key: true, index: false
      t.references :requested_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.date :month, null: false
      t.string :title, null: false
      t.integer :amount_cents, null: false
      t.boolean :completed, null: false, default: false

      t.timestamps
    end

    # Serves listing a budget's requests for a month, and lookups by budget.
    add_index :budget_requests, [ :budget_id, :month ]
  end
end
