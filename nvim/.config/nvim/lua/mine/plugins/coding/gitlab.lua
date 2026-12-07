local function jump_diff_hunk(direction)
    return function()
        local view = require("diffview.lib").get_current_view()
        local layout = view and view.cur_layout
        local win = layout and layout:get_main_win()
        if not win or not vim.api.nvim_win_is_valid(win.id) or not vim.wo[win.id].diff then
            return
        end

        local count = vim.v.count1
        vim.api.nvim_win_call(win.id, function()
            vim.cmd.normal({ tostring(count) .. direction .. "c", bang = true })
            vim.cmd.normal({ "zz", bang = true })
        end)
        layout:sync_scroll()
    end
end

return {
    "huytran2000-hcmus/gitlab.nvim",
    branch = "compat/gitlab-13",
    dependencies = {
        "MunifTanjim/nui.nvim",
        {
            "dlyongemallo/diffview-plus.nvim",
            opts = {
                keymaps = {
                    view = { ["gl"] = false },
                    file_panel = {
                        ["gl"] = false,
                        { "n", "]c", jump_diff_hunk("]"), { desc = "Next diff hunk (keep file panel focus)" } },
                        { "n", "[c", jump_diff_hunk("["), { desc = "Previous diff hunk (keep file panel focus)" } },
                    },
                },
            },
        },
        "nvim-tree/nvim-web-devicons",
    },
    opts = {
        emojis = { version = "1" },
        keymaps = {
            global = {
                add_assignee = "<leader>glaa",
                delete_assignee = "<leader>glad",
                add_label = "<leader>glla",
                delete_label = "<leader>glld",
                add_reviewer = "<leader>glra",
                delete_reviewer = "<leader>glrd",
                approve = "<leader>glA",
                revoke = "<leader>glR",
                merge = "<leader>glM",
                set_auto_merge = "<leader>glm",
                rebase = "<leader>glrr",
                rebase_skip_ci = "<leader>glrs",
                rebase_force = "<leader>glrf",
                create_mr = "<leader>glC",
                choose_merge_request = "<leader>glc",
                start_review = "<leader>glS",
                reload_review = "<leader>gl<C-R>",
                summary = "<leader>gls",
                copy_mr_url = "<leader>glu",
                open_in_browser = "<leader>glo",
                create_note = "<leader>gln",
                pipeline = "<leader>glp",
                toggle_discussions = "<leader>gld",
                toggle_draft_mode = "<leader>glD",
                publish_all_drafts = "<leader>glP",
            },
        },
    },
    keys = {
        { "<leader>glc", function() require("gitlab").choose_merge_request() end, desc = "GitLab: Choose merge request" },
        { "<leader>glS", function() require("gitlab").review() end, desc = "GitLab: Review current branch" },
        { "<leader>glQ", "<cmd>DiffviewClose<cr>", desc = "GitLab: Close review" },
        { "<leader>gls", function() require("gitlab").summary() end, desc = "GitLab: Merge request summary" },
        { "<leader>gld", function() require("gitlab").toggle_discussions() end, desc = "GitLab: Toggle discussions" },
        { "<leader>glp", function() require("gitlab").pipeline() end, desc = "GitLab: Pipeline status" },
        { "<leader>glo", function() require("gitlab").open_in_browser() end, desc = "GitLab: Open in browser" },
    },
}
