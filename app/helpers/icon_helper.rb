module IconHelper
  def play_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.polygon(points: '5,3 19,12 5,21')
    end
  end

  def pause_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M6 19h4V5H6v14zm8-14v14h4V5h-4z')
    end
  end

  def shuffle_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M10.59 9.17L5.41 4 4 5.41l5.17 5.17 1.42-1.41zM14.5 4l2.04 2.04L4 18.59 5.41 20 17.96 7.46 20 9.5V4h-5.5zm.33 9.41l-1.41 1.41 3.13 3.13L14.5 20H20v-5.5l-2.04 2.04-3.13-3.13z')
    end
  end

  def kebab_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      safe_join([
        tag.circle(cx: '12', cy: '5', r: '2'),
        tag.circle(cx: '12', cy: '12', r: '2'),
        tag.circle(cx: '12', cy: '19', r: '2')
      ])
    end
  end

  def youtube_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M10 15l5.19-3L10 9v6m11.56-7.83c.13.47.22 1.1.28 1.9.07.8.1 1.49.1 2.09L22 12c0 2.19-.16 3.8-.44 4.83-.25.9-.83 1.48-1.73 1.73-.47.13-1.33.22-2.65.28-1.3.07-2.49.1-3.59.1L12 19c-4.19 0-6.8-.16-7.83-.44-.9-.25-1.48-.83-1.73-1.73-.13-.47-.22-1.1-.28-1.9-.07-.8-.1-1.49-.1-2.09L2 12c0-2.19.16-3.8.44-4.83.25-.9.83-1.48 1.73-1.73.47-.13 1.33-.22 2.65-.28 1.3-.07 2.49-.1 3.59-.1L12 5c4.19 0 6.8.16 7.83.44.9.25 1.48.83 1.73 1.73z')
    end
  end

  def refresh_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M17.65 6.35A7.958 7.958 0 0012 4c-4.42 0-7.99 3.58-7.99 8s3.57 8 7.99 8c3.73 0 6.84-2.55 7.73-6h-2.08A5.99 5.99 0 0112 18c-3.31 0-6-2.69-6-6s2.69-6 6-6c1.66 0 3.14.69 4.22 1.78L13 11h7V4l-2.35 2.35z')
    end
  end

  def article_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M19 3H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2zm-5 14H7v-2h7v2zm3-4H7v-2h10v2zm0-4H7V7h10v2z')
    end
  end

  def delete_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M6 19c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7H6v12zM19 4h-3.5l-1-1h-5l-1 1H5v2h14V4z')
    end
  end

  def edit_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M3 17.25V21h3.75L17.81 9.94l-3.75-3.75L3 17.25zM20.71 7.04c.39-.39.39-1.02 0-1.41l-2.34-2.34c-.39-.39-1.02-.39-1.41 0l-1.83 1.83 3.75 3.75 1.83-1.83z')
    end
  end

  def airplay_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M6 22h12l-6-6-6 6zM21 3H3c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h4v-2H3V5h18v12h-4v2h4c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2z')
    end
  end

  def next_icon(css_class: nil)
    tag.svg(viewBox: '0 0 24 24', fill: 'currentColor', class: css_class) do
      tag.path(d: 'M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z')
    end
  end
end
