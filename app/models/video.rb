class Video < ApplicationRecord
  include Video::Processable
  include Video::Enrichable

  belongs_to :playlist, counter_cache: true, touch: true

  validates :title, presence: true
  validates :youtube_video_id, presence: true
  validates :position, presence: true
end
