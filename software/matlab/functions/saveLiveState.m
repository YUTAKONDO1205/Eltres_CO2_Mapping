function saveLiveState(state, cfg)
if ~isfield(cfg, 'stateFilePath') || strlength(string(cfg.stateFilePath)) == 0
    return;
end

stateFilePath = string(cfg.stateFilePath);
ensureParentFolder(stateFilePath);
save(stateFilePath, 'state');
end

function ensureParentFolder(filePath)
parentFolder = fileparts(char(filePath));
if strlength(string(parentFolder)) == 0
    return;
end

if ~isfolder(parentFolder)
    mkdir(parentFolder);
end
end
