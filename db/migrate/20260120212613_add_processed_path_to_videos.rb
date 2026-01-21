class AddProcessedPathToVideos < ActiveRecord::Migration[8.1]
  def change
    add_column :videos, :processed_path, :string
  end
end
