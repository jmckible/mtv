class Video < ApplicationRecord
  belongs_to :playlist, counter_cache: true

  validates :title, presence: true
  validates :youtube_video_id, presence: true
  validates :position, presence: true
end
