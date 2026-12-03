# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Console private tokens', feature_category: :system_access do
  let_it_be(:console_token) { create(:personal_access_token, scopes: [:api]) }
  let_it_be(:ordinary_token) { create(:personal_access_token, scopes: [:read_user]) }

  let(:origin_secret) { SecureRandom.hex(32) }
  let(:private_headers) { { 'X-GitLab-Console-Origin-Secret' => origin_secret } }

  before do
    stub_const('Gitlab::Auth::ConsoleTokenSource::SOURCE_DIGESTS',
      { console_token.user_id.to_s => Digest::SHA256.hexdigest(origin_secret) })
  end

  it 'rejects the Console token without a verified source' do
    get api('/user'), headers: { 'PRIVATE-TOKEN' => console_token.token }

    expect(response).to have_gitlab_http_status(:unauthorized)
  end

  it 'rejects a caller-provided source header with the wrong secret' do
    get api('/user'), headers: {
      'PRIVATE-TOKEN' => console_token.token,
      'X-GitLab-Console-Origin-Secret' => SecureRandom.hex(32)
    }

    expect(response).to have_gitlab_http_status(:unauthorized)
  end

  it 'allows the Console token on REST through the verified source' do
    get api('/user'), headers: private_headers.merge('PRIVATE-TOKEN' => console_token.token)

    expect(response).to have_gitlab_http_status(:ok)
    expect(json_response['id']).to eq(console_token.user_id)
  end

  it 'keeps normal API tokens working without the private listener' do
    get api('/user'), headers: { 'PRIVATE-TOKEN' => ordinary_token.token }

    expect(response).to have_gitlab_http_status(:ok)
  end

  it 'rejects a revoked Console token through the verified source' do
    revoked = create(:personal_access_token, :revoked, user: console_token.user, scopes: [:api])

    get api('/user'), headers: private_headers.merge('PRIVATE-TOKEN' => revoked.token)

    expect(response).to have_gitlab_http_status(:unauthorized)
  end

  it 'rejects REST authentication with insufficient scope through the verified source' do
    token = create(:personal_access_token, user: console_token.user, scopes: [:read_repository])

    get api('/user'), headers: private_headers.merge('PRIVATE-TOKEN' => token.token)

    expect(response).to have_gitlab_http_status(:forbidden)
  end

  it 'rejects using the Console token to authenticate to GraphQL' do
    post '/api/graphql', params: { query: '{ currentUser { id } }' },
      headers: private_headers.merge('Authorization' => "Bearer #{console_token.token}")

    expect(response).to have_gitlab_http_status(:unauthorized)
  end
end
