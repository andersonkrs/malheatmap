require "test_helper"

class MetricsTest < ActionDispatch::IntegrationTest
  test "blocks requests without credentials" do
    get "/metrics"

    assert_response :unauthorized
  end

  test "blocks requests with wrong credentials" do
    get "/metrics", headers: { "HTTP_AUTHORIZATION" => authorization("secret", "wrong") }

    assert_response :unauthorized
  end

  test "exports both sync results" do
    get "/metrics", headers: { "HTTP_AUTHORIZATION" => authorization("secret", "secret") }

    assert_response :ok
    assert_match(/^mal_sync_total\{result="success"\}/, response.body)
    assert_match(/^mal_sync_total\{result="failure"\}/, response.body)
  end

  private

  def authorization(username, password)
    ActionController::HttpAuthentication::Basic.encode_credentials(username, password)
  end
end
