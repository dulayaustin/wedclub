class ReplaceEventThemeWithDescriptionAndColors < ActiveRecord::Migration[8.1]
  def up
    rename_column :events, :theme, :theme_description
    change_column :events, :theme_description, :text
    add_column :events, :theme_colors, :jsonb, default: [], null: false
  end

  def down
    remove_column :events, :theme_colors
    change_column :events, :theme_description, :string
    rename_column :events, :theme_description, :theme
  end
end
