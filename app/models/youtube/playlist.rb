class YouTube::Playlist
  attr_reader :id, :title, :thumbnail_url

  def initialize(api_item)
    @id = api_item['id']
    snippet = api_item['snippet']
    @title = snippet['title']
    @thumbnail_url = YouTube.best_thumbnail snippet['thumbnails']
  end
end
