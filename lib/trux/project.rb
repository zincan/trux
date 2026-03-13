# frozen_string_literal: true

module Trux
  class Project
    attr_reader :name, :repo, :worktree_dir, :branch_convention, :pre_window, :on_start,
                :windows, :worktree_path, :branch, :options

    def self.load(name, options = {})
      Config.validate!(name)
      path = Config.project(name)
      yaml = YAML.safe_load(File.read(path), permitted_classes: [Symbol])
      new(yaml, options)
    end

    def self.from_flags(options = {})
      yaml = flags_to_yaml(options)
      new(yaml, options)
    end

    def initialize(yaml, options = {})
      @options = options
      @name = yaml["name"]
      @repo = File.expand_path(yaml["repo"] || ".")
      @worktree_dir = File.expand_path(yaml["worktree_dir"] || "~/worktrees/#{@name}")
      @branch_convention = yaml["branch_convention"]
      @pre_window = yaml["pre_window"]
      @on_start = yaml["on_start"]
      @windows = (yaml["windows"] || [{ "shell" => nil }]).each_with_index.map do |w, i|
        Window.new(w, i, self)
      end
    end

    def resolve_branch(branch_arg = nil)
      @branch = branch_arg ||
                @options[:branch] ||
                (@branch_convention&.gsub("<name>", @name)) ||
                @name
    end

    def create_worktree!(branch:)
      wt = Worktree.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: branch)
      @worktree_path = wt.create!
    end

    def run!
      resolve_branch
      create_worktree!(branch: @branch)
      script = render

      Config.save_session(@name, {
        "worktree_path" => @worktree_path,
        "repo" => @repo,
        "branch" => @branch,
        "started_at" => Time.now.iso8601
      })

      if @options[:no_attach]
        system("bash", "-c", script)
      else
        exec("bash", "-c", script)
      end
    end

    def render
      cmds = []
      first_window_name = @windows.first&.name || "shell"
      cmds << "tmux new-session -d -s #{esc(@name)} -n #{esc(first_window_name)} -c #{esc(@worktree_path)}"

      cmds << "tmux send-keys -t #{esc(@name)} #{esc(@on_start)} C-m" if @on_start

      @windows.each { |w| cmds.concat(w.tmux_commands) }

      cmds << "tmux select-window -t #{esc("#{@name}:#{base_window_index}")}"
      cmds << "tmux attach-session -t #{esc(@name)}" unless @options[:no_attach]

      cmds.join("\n")
    end

    def to_json_status
      JSON.generate({
        name: @name,
        worktree_path: @worktree_path,
        branch: @branch,
        tmux_session: @name,
        status: "started"
      })
    end

    def base_window_index
      @base_window_index ||= fetch_tmux_option("base-index", 0)
    end

    def base_pane_index
      @base_pane_index ||= fetch_tmux_option("pane-base-index", 0)
    end

    private

    def esc(str)
      Shellwords.escape(str.to_s)
    end

    def fetch_tmux_option(option, default)
      out, _, status = Open3.capture3("tmux", "show-option", "-gv", option)
      status.success? ? out.strip.to_i : default
    rescue Errno::ENOENT
      default
    end

    def self.flags_to_yaml(options)
      yaml = { "name" => options[:name] || options["name"] }
      yaml["repo"] = options[:repo] if options[:repo]
      yaml["worktree_dir"] = options[:worktree_dir] if options[:worktree_dir]
      yaml["branch_convention"] = options[:branch_convention] if options[:branch_convention]
      yaml["pre_window"] = options[:pre_window] if options[:pre_window]
      yaml["on_start"] = options[:on_start] if options[:on_start]
      yaml["windows"] = parse_windows_flag(options[:windows]) if options[:windows]
      yaml
    end

    def self.parse_windows_flag(windows_str)
      windows_str.split("|").map do |win_str|
        name_rest = win_str.split(":", 2)
        if name_rest.length == 2
          window_name = name_rest[0]
          rest = name_rest[1]

          # Check for layout specification: "name:layout=main-vertical:cmd1,cmd2"
          if rest.include?(":") && rest.split(":", 2)[0].start_with?("layout=")
            layout_part, cmds_part = rest.split(":", 2)
            layout = layout_part.sub("layout=", "")
            panes = cmds_part.split(",").map(&:strip)
            { window_name => { "layout" => layout, "panes" => panes } }
          else
            panes = rest.split(",").map(&:strip)
            if panes.length == 1
              { window_name => panes.first }
            else
              { window_name => { "panes" => panes } }
            end
          end
        else
          win_str.strip
        end
      end
    end
  end
end
