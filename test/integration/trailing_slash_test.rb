require "test_helper"

class TrailingSlashTest < ActionDispatch::IntegrationTest
  test "redirects page URL without trailing slash" do
    get "/tarify"
    assert_response :moved_permanently
    assert_redirected_to "/tarify/"
  end

  test "keeps query string on redirect" do
    get "/tarify?utm_source=test"
    assert_redirected_to "/tarify/?utm_source=test"
  end

  test "does not redirect URLs with a file extension" do
    get "/robots.txt"
    assert_response :success
  end

  test "does not redirect the root URL" do
    get "/"
    assert_response :success
  end

  test "does not redirect excluded namespaces" do
    get "/up"
    assert_response :success
  end
end
