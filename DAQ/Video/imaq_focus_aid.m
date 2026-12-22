function imaq_focus_aid(app)
% Focus aid for the BitPlayer camera Preview (2026-12-17).
%
% Opens by itself after Adjust ROI (Apply or Cancel; cfg.focus_after_roi
% in camera_config.m). Also from the Command Window, after the Debug
% button, with the camera ON:   imaq_focus_aid(app)
%
% Preview OFF: the camera image is shown in the Focus aid window only.
% Preview ON : the Preview goes on in BitPlayer and the Focus aid uses
%              its frames (a camera sends its image to one place only).
%
% The "Focus aid" window shows:
%   - top left : the whole camera image, with a yellow box on the area
%                that is measured. Click the pupil there to move the box.
%   - bottom left: that area enlarged; edges in red (the sharpest 5 %)
%   - right    : focus value over time and its maximum so far. Turn the
%                focus ring slowly through the best point and back: the
%                value peaks at the best focus. The title turns green
%                within 5 % of the maximum.
%
% Mouse: click the pupil in the top-left image (the box is centred there).
% Keys in the Focus aid window:
%   + / -  bigger / smaller area
%   r      reset the maximum (after moving the camera or the mouse)
%   e      red edges on / off
%   q      close (or close the window); the Preview is as before
%
% Focus value: mean squared Sobel gradient in the area divided by the
% squared mean brightness (x 100), so that a change of the LED brightness
% changes it little. Larger = sharper. Compare values only for the same
% area and the same mouse/eye; the absolute number has no meaning.
%
% The area is kept for the next time (setpref 'BitPlayer', 'focus_box').

if ~isprop(app, 'imaq') || ~isfield(app.imaq, 'vid') || ~isvalid(app.imaq.vid)
    error('imaq_focus_aid:NoCamera', 'Camera is not ON.');
end
vid = app.imaq.vid;
% only one Focus aid at a time (closing it restores the Preview)
old = findall(0, 'Type', 'figure', 'Name', 'Focus aid (BitPlayer)');
if ~isempty(old)
    close(old);
end
hImage = findobj(app.CameraUIAxes, 'Type', 'image');
% Preview ON in BitPlayer: use its frames; otherwise our own image
useApp = ~isempty(hImage) && app.CameraPreviewButton.Value;
if useApp
    hImage = hImage(1);
end

%% State shared with the nested functions
roi = double(vid.ROIPosition);
W = roi(3);
H = roi(4);
box = getpref('BitPlayer', 'focus_box', []);   % [x0 y0 w h], ROI pixels
if numel(box) ~= 4
    box = [round(W/2) - 40, round(H/2) - 40, 80, 80];
end
nHist = 300;
hist = nan(1, nHist);
maxv = 0;
showEdges = true;
t0 = tic;
tLast = -inf;
sob = [1 0 -1; 2 0 -2; 1 0 -1];
box = clamp_box(box);

%% Window
fig = figure('Name', 'Focus aid (BitPlayer)', 'NumberTitle', 'off', ...
    'Color', [0.15 0.15 0.15], 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Position', [100 100 900 520], ...
    'KeyPressFcn', @on_key, 'CloseRequestFcn', @on_close);

axO = axes(fig, 'Position', [0.03 0.55 0.40 0.40]);
hO = image(axO, zeros(H, W, 'uint8'));
colormap(axO, gray(256));
axis(axO, 'image', 'off');
hold(axO, 'on');
hBox = rectangle(axO, 'Position', [box(1) + 0.5, box(2) + 0.5, box(3), box(4)], ...
    'EdgeColor', 'y', 'LineWidth', 1.5, 'PickableParts', 'none');
% a click on the image moves the box there (no ginput: 2026-12-22, ginput
% failed when a key was pressed or the window closed while it waited)
hO.ButtonDownFcn = @on_click;
title(axO, 'click the pupil   +/-: size', 'Color', 'w', 'FontSize', 9);

axZ = axes(fig, 'Position', [0.03 0.04 0.40 0.45]);
hZ = image(axZ, zeros(box(4), box(3), 'uint8'));
colormap(axZ, gray(256));
axis(axZ, 'image', 'off');
hold(axZ, 'on');
hE = image(axZ, cat(3, ones(box(4), box(3)), zeros(box(4), box(3)), zeros(box(4), box(3))), ...
    'AlphaData', zeros(box(4), box(3)));
title(axZ, 'area (red: edges, e: on/off)', 'Color', 'w', 'FontSize', 9);

axF = axes(fig, 'Position', [0.52 0.12 0.45 0.76], 'Color', 'k', ...
    'XColor', [0.8 0.8 0.8], 'YColor', [0.8 0.8 0.8]);
hold(axF, 'on');
hL = plot(axF, 1:nHist, hist, 'w-', 'LineWidth', 1.5);
hM = plot(axF, [1 nHist], [nan nan], 'g--');
xlim(axF, [1 nHist]);
xlabel(axF, 'updates (about 15 per s)');
ylabel(axF, 'focus value');
hT = title(axF, 'Focus', 'Color', 'w', 'FontSize', 16);
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.52 0.01 0.45 0.05], 'BackgroundColor', [0.15 0.15 0.15], ...
    'ForegroundColor', [0.8 0.8 0.8], 'FontSize', 9, ...
    'String', 'r: reset max   q: close   (turn the ring slowly through the peak)');

%% Hook into the Preview: our function draws each Preview frame
stoppreview(vid);
if useApp
    setappdata(hImage, 'UpdatePreviewWindowFcn', @on_frame);
    preview(vid, hImage);
else
    % The image of an earlier BitPlayer Preview stays tied to the camera
    % even after stoppreview, and preview() then refuses a new image
    % ("already associated with another custom image handle",
    % 2026-12-22). Delete it: the Preview button makes a new one.
    delete(findobj(app.CameraUIAxes, 'Type', 'image'));
    hImage = hO;     % the camera image goes to the overview image
    setappdata(hImage, 'UpdatePreviewWindowFcn', @on_frame);
    preview(vid, hImage);
end
fprintf('Focus aid: on. Click the pupil in its window; keys: +/- size, r reset max, e edges, q close.\n');

%% ---------------------------------------------------------------
    function on_frame(~, event, himage)
        % Preview frame: show it in BitPlayer as usual, then (about 15
        % times per s) update the Focus aid window.
        himage.CData = event.Data;
        if ~isvalid(fig)
            return
        end
        el = toc(t0);
        if el - tLast < 1/15
            return
        end
        tLast = el;
        f = event.Data;
        if size(f, 3) > 1
            f = f(:, :, 1);
        end
        [fh, fw] = size(f);
        if fw ~= W || fh ~= H   % ROI was changed
            W = fw;
            H = fh;
            hO.CData = f;
            hO.XData = [1 W];
            hO.YData = [1 H];
            axis(axO, 'image');
            set_box(box);
        end
        b = clamp_box(box);
        c = f(b(2) + 1:b(2) + b(4), b(1) + 1:b(1) + b(3));
        cdb = double(c);
        gx = conv2(cdb, sob, 'valid');
        gy = conv2(cdb, sob', 'valid');
        G = gx.^2 + gy.^2;
        v = 100 * mean(G(:)) / max(mean(cdb(:))^2, 1);

        hist = [hist(2:end), v];
        maxv = max(maxv, v);

        hO.CData = f;
        hZ.CData = c;
        if showEdges
            g = sort(G(:));
            thr = g(max(1, round(0.95 * numel(g))));
            m = zeros(size(c));
            m(2:end - 1, 2:end - 1) = G >= thr;
            hE.AlphaData = 0.7 * m;
        else
            hE.AlphaData = zeros(size(c));
        end
        hL.YData = hist;
        hM.YData = [maxv maxv];
        pct = 100 * v / max(maxv, eps);
        hT.String = sprintf('Focus %.1f   (max %.1f, %.0f%%)', v, maxv, pct);
        if pct >= 95
            hT.Color = [0.3 1 0.3];
        else
            hT.Color = [1 1 1];
        end
        drawnow limitrate
    end

    function b = clamp_box(b)
        b = round(b);
        b(3) = min(max(b(3), 16), W);
        b(4) = min(max(b(4), 16), H);
        b(1) = min(max(b(1), 0), W - b(3));
        b(2) = min(max(b(2), 0), H - b(4));
    end

    function set_box(b)
        box = clamp_box(b);
        hBox.Position = [box(1) + 0.5, box(2) + 0.5, box(3), box(4)];
        z = zeros(box(4), box(3));
        hE.CData = cat(3, ones(box(4), box(3)), z, z);
        hE.AlphaData = z;
        hZ.CData = zeros(box(4), box(3), 'uint8');
        hZ.XData = [1 box(3)];
        hZ.YData = [1 box(4)];
        hE.XData = [1 box(3)];
        hE.YData = [1 box(4)];
        axis(axZ, 'image');
        hist(:) = nan;
        maxv = 0;
        setpref('BitPlayer', 'focus_box', box);
    end

    function on_click(~, ~)
        if ~isvalid(fig)
            return
        end
        cp = axO.CurrentPoint;
        set_box([cp(1, 1) - box(3)/2, cp(1, 2) - box(4)/2, box(3), box(4)]);
    end

    function on_key(~, evt)
        if ~isvalid(fig)
            return
        end
        switch evt.Character
            case {'+', '='}
                set_box([box(1) - 8, box(2) - 8, box(3) + 16, box(4) + 16]);
            case '-'
                set_box([box(1) + 8, box(2) + 8, box(3) - 16, box(4) - 16]);
            case 'r'
                hist(:) = nan;
                maxv = 0;
            case 'e'
                showEdges = ~showEdges;
            case 'q'
                on_close();
        end
    end

    function on_close(~, ~)
        % back to the Preview as before
        try
            if isvalid(vid)
                stoppreview(vid);
            end
            if isvalid(hImage) && isappdata(hImage, 'UpdatePreviewWindowFcn')
                rmappdata(hImage, 'UpdatePreviewWindowFcn');
            end
            if useApp && isvalid(vid) && app.CameraPreviewButton.Value
                preview(vid, hImage);
            end
        catch ME
            warning('imaq_focus_aid:Close', 'Preview not restored (%s). Press Preview off and on.', ME.message);
        end
        if isvalid(fig)
            delete(fig);
            fprintf('Focus aid: off.\n');
        end
    end

end
