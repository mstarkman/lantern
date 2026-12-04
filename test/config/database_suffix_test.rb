require "test_helper"
require "tmpdir"

class DatabaseSuffixTest < ActiveSupport::TestCase
  test "main checkout (.git directory) gets no suffix" do
    Dir.mktmpdir do |root|
      Dir.mkdir(File.join(root, ".git"))
      assert_equal "", DatabaseSuffix.for(root: root, env: {})
    end
  end

  test "linked worktree (.git file) uses its directory name" do
    Dir.mktmpdir do |dir|
      root = File.join(dir, "issue-12-Add-Budgets")
      Dir.mkdir(root)
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      assert_equal "_issue_12_add_budgets", DatabaseSuffix.for(root: root, env: {})
    end
  end

  test "LANTERN_DB_SUFFIX overrides detection, and empty turns it off" do
    Dir.mktmpdir do |root|
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      assert_equal "_mine", DatabaseSuffix.for(root: root, env: { "LANTERN_DB_SUFFIX" => "mine" })
      assert_equal "", DatabaseSuffix.for(root: root, env: { "LANTERN_DB_SUFFIX" => "" })
    end
  end

  test "suffix is truncated to fit Postgres' 63-byte name limit" do
    suffix = DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "a" * 100 })
    assert_operator "lantern_development#{suffix}-99".bytesize, :<=, 63
  end
end
