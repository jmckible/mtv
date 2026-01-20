class AddOverridesToVideos < ActiveRecord::Migration[8.1]
  def change
    add_column :videos, :artist_overridden, :boolean, default: false, null: false
    add_column :videos, :title_overridden, :boolean, default: false, null: false
  end
end
