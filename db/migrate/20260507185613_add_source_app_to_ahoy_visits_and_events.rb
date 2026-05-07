class AddSourceAppToAhoyVisitsAndEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :ahoy_visits, :source_app, :string
    add_column :ahoy_events, :source_app, :string
  end
end
