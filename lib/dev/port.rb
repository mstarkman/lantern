require "digest"

module Lantern
  module Dev
    # Picks the port bin/dev serves on, so the main checkout and each git
    # worktree can run their servers at the same time.
    #
    # PORT wins when it is set. The main checkout gets 3000. A linked git
    # worktree, whose .git is a file rather than a directory, gets a port from
    # 3001 to 3999 derived from a SHA-256 of its directory name, so the same
    # worktree always gets the same port. Two worktrees can collide (1 in 999);
    # set PORT in one of them if that happens.
    class Port
      MAIN = 3000
      WORKTREE_RANGE = 999

      def self.for(root:, env: ENV)
        return Integer(env["PORT"]) if env["PORT"].to_s != ""
        return MAIN unless File.file?(File.join(root, ".git"))

        MAIN + 1 + (Digest::SHA256.hexdigest(File.basename(root)).to_i(16) % WORKTREE_RANGE)
      end
    end
  end
end
