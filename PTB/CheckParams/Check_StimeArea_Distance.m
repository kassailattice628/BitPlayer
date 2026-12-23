function Check_StimeArea_Distance(app)
%
% When DecodeSC(s) are selected,
% Check and Set stim size;

sobj = app.sobj;

% update stim area.
sobj.Distance = app.Distance.Value;
% update stim number of grid (Divide) -- 'Decode SC'/'Decode test'は
% Div_gridを別のGUI部品(CheckerDivDropDown、SetChecker.m/
% CheckerDivDropDownValueChanged参照)が担当しているので、ここで
% app.Divide.Value(非表示・無関係な値)で上書きしない
% (既存バグ、2026-09-08発見: 上書きされた誤ったDiv_gridが
% Set_RandCheckerに渡ってChecker_RECTが壊れる)。
switch sobj.Pattern
    case {'Decode SC', 'Decode test'}
        % sobj.Div_gridはCheckerDivDropDown側が既に正しく設定済み
    otherwise
        sobj.Div_grid = app.Divide.Value;
end


%%
% Define stim area (sobj.Distance:60 deg -> variable)
Area_deg = [0, 0, sobj.Distance, sobj.Distance];
Area_pix = Deg2Pix(Area_deg, sobj.MonitorDist, sobj.Pixelpitch);

% Get stim center (FixPos in DivNum^2 matrix)
Pos_list = Get_StimCenter_in_matrix(sobj.RECT, sobj.DivNum);
C = Pos_list(sobj.FixPos, :);

% Get corner position in pix (left, top, right, bottom)
Area = CenterRectOnPointd(Area_pix, C(1), C(2));

%Check stim area (Photo sensor area is 50 pix^2 on left bottom corner)
% 2026-12-22: the position is never changed here any more. Before, an
% area that did not fit reset the position to 9x9 #41 and 40 deg, so a
% stimulus centred on the receptive field (Get Fine Position) moved to the
% screen centre. Now the centre stays; the part outside the screen is
% simply not shown, and the Command Window says so.
deg_per_pix = sobj.Distance / max(Area_pix(3), 1);
out = [1 - Area(1), 1 - Area(2), Area(3) - sobj.scr.width, Area(4) - sobj.scr.height];
sides = {'left', 'top', 'right', 'bottom'};
msg = {};
for k = 1:4
    if out(k) > 0
        msg{end + 1} = sprintf('%s %.1f deg', sides{k}, out(k) * deg_per_pix); %#ok<AGROW>
    end
end
if ~isempty(msg)
    fprintf(['Stimulus area (%g deg at %dx%d #%d) goes off the screen: %s. ', ...
        'Centre kept; that part is not shown.\n'], ...
        sobj.Distance, sobj.DivNum, sobj.FixPos, strjoin(msg, ', '));
end
if Area(1) < 50 && Area(4) > sobj.scr.height - 50
    % the stimulus may cover the photo sensor square (stimulus timing)
    warning('Check_StimeArea_Distance:PhotoSensor', ...
        ['Stimulus area (%g deg at %dx%d #%d) reaches the photo sensor corner ', ...
        '(bottom left): the photo sensor signal may show the stimulus too.'], ...
        sobj.Distance, sobj.DivNum, sobj.FixPos);
end

%% Return

app.sobj = sobj;

% Checker_RECT(実際に描画するチェッカーパターンの画面上の座標)は
% sobj.Distance/Div_gridから計算されるが、これまでDistance変更時に
% 再計算するトリガーが無く、パターン選択時・CheckerDivDropDown変更時
% にしか更新されなかった(既存バグ、2026-09-08発見)。Checker_RECTを
% 使うパターンでのみ、ここでSet_RandCheckerを呼んで揃える。
switch app.sobj.Pattern
    case {'Decode SC', 'Decode test'}
        Set_RandChecker(app);
end


end
