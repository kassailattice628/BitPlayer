function [F_neuron, Mask_rois, centroid, imgsz] =...
    Load_Fall_suite2p(im, d, f)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%input
%1, app.imgobj
%2, dirname
%3, fname

% structures of suite2p Fall.mat
% F: ROI fluorescence
% Fneu: Neuropil fluorescence
% iscell: ROI is cell or not (1/0)
% stat: other inof. like ROI position

%output
%1, calculated dFF
%2, image Masks of neurons' roi
%3, centroid of nurons' roi
%4, image size [rows, columns] used for the masks: suite2p's ops.Ly /
%   ops.Lx when Fall.mat has ops (2026-12-24), else im.imgsz
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Load mat file
load([d, f], 'F', 'Fneu', 'iscell', 'stat');

% Image size of the suite2p data (2026-12-24). The masks were made with
% im.imgsz (GUI Image Size or the FV metadata), which can differ from the
% images suite2p worked on; ops.Ly x ops.Lx is the size of those.
imgsz = im.imgsz;
if isscalar(imgsz)
    imgsz = [imgsz, imgsz];
end
S = load([d, f], 'ops');
if isfield(S, 'ops') && isfield(S.ops, 'Ly') && isfield(S.ops, 'Lx')
    sz2p = double([S.ops.Ly, S.ops.Lx]);
    if ~isequal(sz2p, double(imgsz))
        warning('Load_Fall_suite2p:ImageSize', ...
            'Image size %dx%d (im.imgsz) differs from suite2p (%dx%d): suite2p is used.', ...
            imgsz(1), imgsz(2), sz2p(1), sz2p(2));
    end
    imgsz = sz2p;
end
im.imgsz = imgsz;

% Check file
% errordolg('Select suite2p mat file!)
%

rois = find(iscell(:,1)==1);

%% 
F_neuron = F(rois', :) - 0.7*Fneu(rois',:); %Neuropil factor = 0.7
F_neuron = F_neuron';

%% Extract ROI shape and position (and roi center)

Mask_rois = zeros(im.imgsz(1) * im.imgsz(2), length(rois));

% ROI 
centroid = zeros(length(rois), 2);
for i = 1:length(rois)
    n = rois(i);
    a = zeros(im.imgsz(1), im.imgsz(2));
    y = stat{n}.ypix + 1;
    x = stat{n}.xpix + 1;
    for m = 1:length(y)
        a(y(m), x(m)) = 1;
    end
    %figure, imshow(a)
    Mask_rois(:,i) = reshape(a,[im.imgsz(1) * im.imgsz(2), 1]);  
    %
    centroid(i,:) = fliplr(stat{n}.med);
end
%%
Mask_rois = logical(Mask_rois);
centroid = centroid';

end