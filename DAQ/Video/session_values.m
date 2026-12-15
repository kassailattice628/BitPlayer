function v = session_values(cfg)
% Current session values: camera_config.m defaults (cfg.session_defaults),
% replaced field by field by the values last saved with edit_session_info
% (getpref('BitPlayer','session_info')). Fields that no longer exist in
% the defaults (e.g. the old stim_note) are ignored.

if nargin < 1
    cfg = camera_config();
end
v = cfg.session_defaults;
if ispref('BitPlayer', 'session_info')
    last = getpref('BitPlayer', 'session_info');
    names = fieldnames(v);
    for k = 1:numel(names)
        if isstruct(last) && isfield(last, names{k}) && ~isempty(last.(names{k}))
            v.(names{k}) = last.(names{k});
        end
    end
end
end
