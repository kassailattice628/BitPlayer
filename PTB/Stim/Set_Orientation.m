function sobj = Set_Orientation(orientation, sobj)

% Trial number counted from the first stimulus trial (blank loops
% excluded), as in Set_Direction, Set_StimPos_Spot and the others.
% 2026-12-16: sobj.n_in_loop was used here, so with Blankloop = 2 the
% first stimulus was cycle position 3 and the order list was not made yet
% (error in a new MATLAB session; old order for the first block otherwise).
i = sobj.n_in_loop - sobj.Blankloop_times;

switch orientation
    case 'Rand6'
        [ori_list, list_size] = make_list(6);
        %Randomize list
        sobj.Orientation_i_in_list = Get_RandomOrientation(i, list_size, 1);
        sobj.BarOrientation = ori_list(sobj.Orientation_i_in_list);
        
    case 'Rand12'
        [ori_list, list_size] = make_list(12);
        %Randomize list
        sobj.Orientation_i_in_list = Get_RandomOrientation(i, list_size, 1);
        sobj.BarOrientation = ori_list(sobj.Orientation_i_in_list);
        
    case 'Ord6'
        [ori_list, list_size] = make_list(6);
        %Randomize list
        sobj.Orientation_i_in_list = Get_RandomOrientation(i, list_size, 0);
        sobj.BarOrientation = ori_list(sobj.Orientation_i_in_list);
        
    otherwise
        sobj.Orientation_i_in_list = 1;
        sobj.BarOrientation = str2double(orientation);

end

end

%% Get Direction List
function [orientation_list, list_size] = make_list(n)
step = 180/n;
orientation_list = -90+step :step:90;
list_size = length(orientation_list);
end

%% Direction Randomization
function index_list = Get_RandomOrientation(i_in_mainloop, list_size, randomize)

persistent list_order %keep this in this function

%Randomize
i_in_cycle = mod(i_in_mainloop, list_size);

if i_in_cycle == 0
    i_in_cycle = list_size;
end
if i_in_cycle == 1 || numel(list_order) ~= list_size
    %Reset random order (also when no list yet or the list size changed)
    if randomize == 1
        list_order = randperm(list_size);
    else
        list_order = 1:list_size;
    end
end

index_list = list_order(i_in_cycle);
end
