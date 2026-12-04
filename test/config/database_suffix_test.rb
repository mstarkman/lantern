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

  test "short names are kept readable" do
    name = "a" * DatabaseSuffix::MAX_LENGTH
    assert_equal "_#{name}", DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => name })
  end

  test "long names fit Postgres' 63-byte limit with a readable prefix" do
    suffix = DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "issue-42-add-recurring-transactions-for-monthly-bills" })
    assert_match(/\A_issue_42_add_recurring_tran_[0-9a-f]{8}\z/, suffix)
    assert_operator "lantern_development#{suffix}-99".bytesize, :<=, 63
  end

  test "long names that share a prefix get different suffixes" do
    shared = "issue-42-add-recurring-transactions-for-"
    a = DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "#{shared}monthly-bills" })
    b = DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "#{shared}weekly-bills" })
    assert_not_equal a, b
  end

  test "the same long name always gets the same suffix" do
    name = "x" * 80
    assert_equal DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => name }),
      DatabaseSuffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => name })
  end
end
