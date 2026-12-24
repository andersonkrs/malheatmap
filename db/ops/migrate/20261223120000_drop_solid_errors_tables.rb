class DropSolidErrorsTables < ActiveRecord::Migration[8.1]
  def up
    drop_table :solid_errors_occurrences, if_exists: true
    drop_table :solid_errors, if_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
