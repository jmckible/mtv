class AddMetadataToVideos < ActiveRecord::Migration[8.1]
  def change
    add_column :videos, :album, :string
    add_column :videos, :director, :string
    add_column :videos, :album_overridden, :boolean, default: false, null: false
    add_column :videos, :director_overridden, :boolean, default: false, null: false
    add_column :videos, :description, :text
  end
end
