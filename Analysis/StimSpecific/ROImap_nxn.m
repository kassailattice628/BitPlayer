function ROImap_nxn(s, im)
%
% Colorize ROI along with stimulus positions (N x N divisions).
%
% s:    sobj
% im:   imgobj
%
%%

% Image size [rows, columns] of the imaging data (2026-12-24: was
% sqrt(number of pixels), i.e. a square image was assumed)
imgsz = Image_size_rc(im);
imgBG = zeros(size(im.Mask_ROIs, 1), 3);

switch s.Pattern
    case 'Uni'
        div = s.DivNum;
    case 'Fine Mapping'
        div = s.Div_grid;
end

% hue -> along column (=vertical position)
h_list = linspace(0, 0.9, div);
% blightness -> along row (=horizontal position)
v_list = linspace(0.4, 1, div);

% stim position
H = repmat(h_list', 1, div);
V = repmat(v_list, div, 1);

for n1 = 1:div
    for n2 = 1:div
        RGB_stim(n1, n2, :) = hsv2rgb([H(n1, n2), 1, V(n1, n2)]);
    end
end

% Show stim position as color matrix
figure
tiledlayout(1,2)
nexttile;
imagesc(RGB_stim)
daspect([1 1 1])
title("Stim Pos")

%% %%%%%%%%%%%%%%%%%
%
% Calculate best stim position for each ROI
% The color of ROI based on the best stim position using hue & blightness
%
%%%%%%%%%%%%%%%%%%

[val, ind] = max(max(im.dFF_stim_average, [], 1));
val = squeeze(val);   % peak of each ROI
ind = squeeze(ind);   % column (stimulus) of the peak

% Column -> position number in the div x div grid. The columns are the
% positions that were shown (unique, sorted), so column i is position
% i only when all positions were shown (2026-12-24).
if isfield(im, 'stim_list') && numel(im.stim_list) == size(im.dFF_stim_average, 2)
    pos = im.stim_list(ind);
else
    pos = ind;
    if size(im.dFF_stim_average, 2) ~= div^2
        warning('ROImap_nxn:Columns', ['%d stimuli but a %dx%d grid: run the trial ', ...
            'average again (keeps im.stim_list) for correct positions.'], ...
            size(im.dFF_stim_average, 2), div, div);
    end
end
if any(pos > div^2)
    warning('ROImap_nxn:Grid', ['Position numbers up to %d do not fit a %dx%d grid ', ...
        '(was DivNum changed within the file?).'], max(pos), div, div);
end

for i2 = 1:im.Num_ROIs
    if pos(i2) > div^2
        continue
    end
    % Hue for vertical position
    h = H(pos(i2));

    % Blightness for horizontal position
    if val(i2) <= 0.15 %threshold for (2026-12-24: per ROI; was all ROIs)
        %no res cell is not colorized (blightness = 0)
        v = 0;
    else
        v = V(pos(i2));
    end

    HSV_roi = [h, 1, v];
    RGB = hsv2rgb(HSV_roi);
    imgBG(im.Mask_ROIs(:,i2), 1) = RGB(1);
    imgBG(im.Mask_ROIs(:,i2), 2) = RGB(2);
    imgBG(im.Mask_ROIs(:,i2), 3) = RGB(3);
end

% Reshape image
imgBG = reshape(imgBG, [imgsz(1), imgsz(2), 3]);

%Plot max position projection.
nexttile;
imshow(imgBG)
axis ij
axis([0.5, imgsz(2) + 0.5, 0.5, imgsz(1) + 0.5])   % x = columns, y = rows
title("Max Resp Pos")

%% Show Center of 2D Gaussian fit 





%% %%%%%%%%%%%%%%%%%
%
% Reconstruction of viewing location
% by summing up all responded position and 
% The color of ROI based on the best stim position using hue & blightness
%
%%%%%%%%%%%%%%%%%%


end

%%
function rc = Image_size_rc(im)
% [rows, columns] of the image: im.imgsz (a single number = square). It
% must match the ROI masks; it does when Load 2P took the size from
% suite2p (ops.Ly x ops.Lx, Load_Fall_suite2p, 2026-12-24).
np = size(im.Mask_ROIs, 1);
if isfield(im, 'imgsz') && ~isempty(im.imgsz)
    rc = im.imgsz;
    if isscalar(rc)
        rc = [rc, rc];
    end
else
    rc = round(sqrt(np)) * [1 1];
end
if prod(rc) ~= np
    error('ROImap_nxn:ImageSize', ['Image size %dx%d does not match the ROI masks ', ...
        '(%d pixels = %gx%g). Do Load 2P again (the masks were made with another ', ...
        'image size).'], rc(1), rc(2), np, sqrt(np), sqrt(np));
end
end
