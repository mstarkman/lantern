require "test_helper"
require "digest"
require "tmpdir"

class Lantern::Dev::PortTest < ActiveSupport::TestCase
  test "main checkout (.git directory) gets 3000" do
    Dir.mktmpdir do |root|
      Dir.mkdir(File.join(root, ".git"))
      assert_equal 3000, Lantern::Dev::Port.for(root: root, env: {})
    end
  end

  test "linked worktree (.git file) gets a port from 3001 to 3999 based on its directory name" do
    Dir.mktmpdir do |dir|
      root = File.join(dir, "issue-12-add-budgets")
      Dir.mkdir(root)
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      expected = 3001 + Digest::SHA256.hexdigest("issue-12-add-budgets").to_i(16) % 999

      assert_equal expected, Lantern::Dev::Port.for(root: root, env: {})
      assert_includes 3001..3999, expected
    end
  end

  test "different worktree names get different ports" do
    Dir.mktmpdir do |dir|
      ports = %w[budgets transactions].map do |name|
        root = File.join(dir, name)
        Dir.mkdir(root)
        File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
        Lantern::Dev::Port.for(root: root, env: {})
      end
      assert_equal 2, ports.uniq.size
    end
  end

  test "PORT overrides detection, and an empty PORT is ignored" do
    Dir.mktmpdir do |root|
      File.write(File.join(root, ".git"), "gitdir: /somewhere/else\n")
      assert_equal 4567, Lantern::Dev::Port.for(root: root, env: { "PORT" => "4567" })
      assert_includes 3001..3999, Lantern::Dev::Port.for(root: root, env: { "PORT" => "" })
    end
  end
end
