return {
    "folke/noice.nvim",
    event = "VeryLazy",
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {
        lsp = {
            override = {
                ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
                ["vim.lsp.util.stylize_markdown"] = true,
                ["cmp.entry.get_documentation"] = true,
            },
        },
        presets = {
            bottom_search = true,
            command_palette = true,
            long_message_to_split = true,
            lsp_doc_border = true,
        },
    },
    keys = {
        { "<leader>nl", "<cmd>Noice last<cr>", desc = "Last message" },
        { "<leader>nh", "<cmd>Noice history<cr>", desc = "Message history" },
        { "<leader>na", "<cmd>Noice all<cr>", desc = "All messages" },
        { "<leader>nd", "<cmd>Noice dismiss<cr>", desc = "Dismiss messages" },
    },
}
