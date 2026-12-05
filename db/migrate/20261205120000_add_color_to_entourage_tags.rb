class AddColorToEntourageTags < ActiveRecord::Migration[8.1]
  def change
    add_column :entourage_tags, :color, :string
  end
end
