module TelegramConfig
  def self.bot_token
    ENV["TELEGRAM_BOT_TOKEN"].presence
  end
end
