require "test_helper"
require "digest"
require "tmpdir"

class Lantern::Database::SuffixTest < ActiveSupport::TestCase
  test "main checkout (.git directory) gets no suffix" do
    Dir.mktmpdir do |root|
      Dir.mkdir(File.join(root, ".git"))
      assert_equal "", Lantern::Database::Suffix.for(root: root, env: {})
    end
  end

  test "linked worktree (.git file) uses a hash of its directory name" do
    Dir.mktmpdir do |dir|
      root = File.join(dir, "issue-12-add-budgets")
      Dir.mkdir(root)
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      expected = "_#{Digest::SHA256.hexdigest("issue-12-add-budgets")[0, 8]}"
      assert_equal expected, Lantern::Database::Suffix.for(root: root, env: {})
    end
  end

  test "LANTERN_DB_SUFFIX overrides detection, and empty turns it off" do
    Dir.mktmpdir do |root|
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      assert_equal "_#{Digest::SHA256.hexdigest("mine")[0, 8]}",
        Lantern::Database::Suffix.for(root: root, env: { "LANTERN_DB_SUFFIX" => "mine" })
      assert_equal "", Lantern::Database::Suffix.for(root: root, env: { "LANTERN_DB_SUFFIX" => "" })
    end
  end

  test "every suffix is an underscore plus 8 hex characters" do
    [ "a", "x" * 200, "Issue 42 / Ünïcode!" ].each do |name|
      assert_match(/\A_[0-9a-f]{8}\z/, Lantern::Database::Suffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => name }))
    end
  end

  test "names that share a long prefix get different suffixes" do
    shared = "issue-42-add-recurring-transactions-for-"
    a = Lantern::Database::Suffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "#{shared}monthly-bills" })
    b = Lantern::Database::Suffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "#{shared}weekly-bills" })
    assert_not_equal a, b
  end

  test "the same name always gets the same suffix" do
    assert_equal Lantern::Database::Suffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "same" }),
      Lantern::Database::Suffix.for(root: "/x", env: { "LANTERN_DB_SUFFIX" => "same" })
  end
end
