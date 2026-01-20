# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.font_src    :self, :data
    policy.img_src     :self, :data, "https://i.ytimg.com", "https://img.youtube.com", "https://yt3.ggpht.com"
    policy.object_src  :none
    policy.script_src  :self, :unsafe_inline, "https://www.youtube.com", "https://www.google.com"
    policy.style_src   :self, :unsafe_inline
    policy.frame_src   "https://www.youtube.com"
    policy.connect_src :self
    policy.media_src   :self, "https://*.googlevideo.com"
  end
end
