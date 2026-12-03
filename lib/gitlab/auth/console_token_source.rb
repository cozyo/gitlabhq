# frozen_string_literal: true

require 'digest'
require 'json'

module Gitlab
  module Auth
    module ConsoleTokenSource
      HEADER = 'HTTP_X_GITLAB_CONSOLE_ORIGIN_SECRET'
      HEX_256 = /\A[0-9a-f]{64}\z/
      SOURCE_DIGESTS = JSON.parse(ENV.fetch('GITLAB_CONSOLE_PRIVATE_TOKEN_SOURCES', '{}')).freeze

      def self.allowed?(token, request: nil)
        return true unless token.is_a?(::PersonalAccessToken)
        return true unless SOURCE_DIGESTS.key?(token.user_id.to_s)

        api_path = Gitlab::Utils.append_path(Gitlab.config.gitlab.relative_url_root, '/api/v4/')
        return false unless request&.path&.start_with?(api_path)

        # The private mTLS listener replaces this header after verifying the client identity.
        secret = request.get_header(HEADER)
        return false unless secret.is_a?(String) && HEX_256.match?(secret)

        expected = SOURCE_DIGESTS.fetch(token.user_id.to_s)
        return false unless expected.is_a?(String) && HEX_256.match?(expected)

        ActiveSupport::SecurityUtils.secure_compare(Digest::SHA256.hexdigest(secret), expected)
      end
    end
  end
end
