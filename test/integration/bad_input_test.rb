require "test_helper"

class BadInputTest < ActionDispatch::IntegrationTest
  test "a post sent as text or a list is a bad request" do
    ["text", [1]].each do |blog|
      post "/blogs", params: { blog: blog }, headers: auth_headers(users(:alice)), as: :json

      assert_response :bad_request
      assert json["error"].present?
    end
  end

  test "a comment sent as text is a bad request" do
    post blog_comments_url(blogs(:alice_post)), params: { comment: "hi" }, headers: auth_headers(users(:bob)), as: :json

    assert_response :bad_request
  end

  test "null characters are refused everywhere" do
    post "/blogs", params: { blog: { title: "a\u0000b", body: "x", tags: ["ok"] } }, headers: auth_headers(users(:alice)), as: :json
    assert_response :bad_request

    post "/blogs", params: { blog: { title: "a", body: "x", tags: ["a\u0000b"] } }, headers: auth_headers(users(:alice)), as: :json
    assert_response :bad_request

    post "/login", params: { username: "a\u0000", password: "x" }, as: :json
    assert_response :bad_request

    get "/blogs?tag=a%00b"
    assert_response :bad_request
  end

  test "a fractional vote is not rounded" do
    post blog_vote_url(blogs(:alice_post)), params: { value: 1.9 }, headers: auth_headers(users(:alice)), as: :json

    assert_response :unprocessable_entity
  end
end
