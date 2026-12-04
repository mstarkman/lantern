require "digest"

module Lantern
  module Database
    # Lets several checkouts of Lantern (git worktrees) share one local Postgres
    # server without sharing databases. config/database.yml appends this suffix
    # to the development and test database names.
    #
    # LANTERN_DB_SUFFIX wins when it is set; setting it to an empty string turns
    # the suffix off. Otherwise a linked git worktree, whose .git is a file
    # rather than a directory, uses its directory name. The main checkout gets
    # no suffix.
    #
    # The name is always hashed: "_" plus the first 8 hex characters of its
    # SHA-256. Every suffix is then the same length and well under Postgres'
    # 63-byte name limit, and the same name always gives the same database.
    class Suffix
      HASH_LENGTH = 8

      def self.for(root:, env: ENV)
        name = env.fetch("LANTERN_DB_SUFFIX") do
          File.file?(File.join(root, ".git")) ? File.basename(root) : ""
        end.to_s

        name.empty? ? "" : "_#{Digest::SHA256.hexdigest(name)[0, HASH_LENGTH]}"
      end
    end
  end
end
