class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :workos_id, null: false, index: { unique: true }
      t.string :email, null: false, index: { unique: true }
      t.string :first_name
      t.string :last_name
      t.boolean :admin, null: false, default: false

      t.timestamps
    end
  end
end
