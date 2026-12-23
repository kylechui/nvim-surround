local M = {}

-- Finds the nearest selection of a given query capture and its source.
---@param capture string The capture to be retrieved.
---@param type string The type of query to get the capture from.
---@return selection|nil @The selection of the capture.
---@nodiscard
M.get_selection = function(capture, type)
    local utils = require("nvim-surround.utils")
    local treesitter = require("nvim-surround.treesitter")

    capture = capture:gsub("^@", "")
    return treesitter.find_selection(function(root, language)
        local query = vim.treesitter.query.get(language, type)
        if not query then
            return nil
        end

        -- Get a list of all selections in the query that match the capture group
        local selections_list = {}
        for id, node in query:iter_captures(root, 0) do
            if query.captures[id] == capture then
                local selection = treesitter.get_node_selection(node)
                selections_list[#selections_list + 1] = { left = selection, right = selection }
            end
        end

        -- Filter out the best pair of selections from the list
        local best_selections = utils.filter_selections_list(selections_list)
        return best_selections and best_selections.left
    end)
end

return M
