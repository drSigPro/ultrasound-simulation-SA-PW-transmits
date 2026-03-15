%% Synthetic Aperture + Planewave Ultrasound Simulation using MUST
% Required: MUST toolbox installed (https://www.creatis.insa-lyon.fr/site7/en/MUST)
% Fixed version: corrects TXDelay in das() for SA and resets TXapodization for PW
% Author: Mahesh Raveendranatha Panicker (drsigpro@gmail.com)

function SA_PW_DatasetGeneration(inputPath,n_PW, n_SA)
% inputPath = 'D:\Work\Research\Projects\2026\FlexibleArrayUltrasound\Codes\Simulations\SIMUS\ReferenceImages_PinsCysts\phantom_0060.png';
[~, inputName, ~] = fileparts(inputPath);
I = imread(inputPath);
% [nl,nc] = size(I);
% figure
% imshow(I,'InitialMagnification','fit')

%% 1. Define the Transducer (Linear Array)
param=getparam('L11-5V');

%% Other parameters
param.fs = 4*param.fc;
param.fnumber = [];
depthofScan= 5e-2;
widthOfScan= 4e-2;
N_rows = 2000;
N_cols = 2000;

%% Define the phantom
xi = linspace(-widthOfScan/2,widthOfScan/2,N_rows);
zi = linspace(0,depthofScan,N_cols);
[X,Z] = meshgrid(xi,zi);
[xs,~,zs,RC] = genscat([widthOfScan depthofScan],param,I);
RC(RC>0.7)=1;

% figure
% scatter(xs*1e2,zs*1e2,2,RC,'filled')
% colormap([hot; 1-hot])
% axis equal ij tight
% set(gca,'XColor','none','box','off')
% title([int2str(numel(RC)) 'scatterers'])
% ylabel('[cm]')

%% Simulate Plane Wave
TXDelay = zeros(1, param.Nelements);

% FIX: Ensure full-aperture apodization for PW (in case script is re-run
% without clear, param.TXapodization from the SA loop would persist)
param.TXapodization = ones(1, param.Nelements);

options.WaitBar = false;
options.ParPool = true;
rf_temp = simus(xs,zs,RC,TXDelay,param,options);
IQ_PW = rf2iq(rf_temp,param.fs,param.fc);
bIQ_PW = das(IQ_PW,X,Z,TXDelay,param);
B_PW = bmode(bIQ_PW,60); % log-compressed image

% figure
% imagesc(xi(1,:)*1e2,zi(:,1)*1e2,B_PW);
% c = colorbar;
% c.YTick = [0 255];
% c.YTickLabel = {'-60 dB','0 dB'};
% colormap gray
% xlabel('[cm]'), ylabel('[cm]')
% title('Single PW (0°)')

%% Simulate Multi-Angle Plane Wave Compounding
PW_angles = linspace(-18, 18, n_PW);  % steering angles in degrees

bIQ_MA = cell(length(PW_angles), 1);

% Reset apodization to full aperture for PW transmissions
param.TXapodization = ones(1, param.Nelements);
param.c = 1540;

tic
for jj = 1:length(PW_angles)
    fprintf('Multi-angle PW: %d/%d (%.1f°)\n', jj, length(PW_angles), PW_angles(jj));

    % Compute per-element TX delays for a steered plane wave
    theta = PW_angles(jj) * pi / 180;  % convert to radians
    elem_pos = ((1:param.Nelements) - (param.Nelements+1)/2) * param.pitch;
    TXDelay_MA = elem_pos * sin(theta) / param.c;
    TXDelay_MA = TXDelay_MA - min(TXDelay_MA);  % ensure all delays >= 0

    options.WaitBar = false;
    options.ParPool = true;
    rf_temp = simus(xs, zs, RC, TXDelay_MA, param, options);
    IQ_MA = rf2iq(rf_temp, param.fs, param.fc);
    bIQ_MA{jj} = das(IQ_MA, X, Z, TXDelay_MA, param);
end
toc

% Coherent compounding: sum beamformed IQ across all angles, then envelope
cIQ_MA = sum(cat(3, bIQ_MA{:}), 3);
B_MA = bmode(cIQ_MA, 60);

% figure
% imagesc(xi(1,:)*1e2, zi(:,1)*1e2, B_MA);
% c = colorbar;
% c.YTick = [0 255];
% c.YTickLabel = {'-60 dB','0 dB'};
% colormap gray
% xlabel('[cm]'), ylabel('[cm]')
% title(sprintf('Multi-Angle PW Coherent Compound (%d angles)', length(PW_angles)))

%% Simulate Synthetic Aperture (Single Element Transmit)
% In SA, we transmit with ONE element at a time and receive with ALL.
% We repeat this for every element in the array.

SA_elements =  double(int8(linspace(1,128,n_SA)));
% SA_elements = sort(randi([1 128],32,1));
IQ_SA = cell(length(SA_elements),1);
bIQ_SA = cell(length(SA_elements),1);
b_mode_SA = cell(length(SA_elements),1);

tic
for ii = 1:length(SA_elements)
    % Create a transmit delay vector where only element 'i' fires to simulate a spherical wave from a single element, delays are 0 for that element.
    % FIX: Use NaN for inactive elements so das() knows they did not transmit.
    % Per MUST docs: "use DELAYS(i) = NaN if element #i was off"
    TXDelay = nan(1, param.Nelements);
    TXDelay(SA_elements(ii)) = 0; % Only the active element has delay = 0
    TXWindow = zeros(1, param.Nelements);
    TXWindow(SA_elements(ii)) = 1; % Only the i-th element is active
    param.TXapodization = TXWindow;
    options.WaitBar = false;
    options.ParPool = true;
    rf_temp = simus(xs,zs,RC,TXDelay,param,options);
    IQ_SA{ii} = rf2iq(rf_temp,param.fs,param.fc);
    bIQ_SA{ii} = das(IQ_SA{ii},X,Z,TXDelay,param);
    b_mode_SA{ii} = bmode(bIQ_SA{ii},60); % log-compressed image
end
toc
%% 3. Post-processing and Visualization

% Coherent compounding: sum beamformed IQ across all transmits, then envelope
cIQ_SA = sum(cat(3, bIQ_SA{:}), 3); % this is the compound beamformed I/Q
B_SA = bmode(cIQ_SA,60); % log-compressed image

% figure
% imagesc(xi(1,:)*1e2,zi(:,1)*1e2,B_SA);
% c = colorbar;
% c.YTick = [0 255];
% c.YTickLabel = {'-60 dB','0 dB'};
% colormap gray
% xlabel('[cm]'), ylabel('[cm]')
% title('SA Coherent Compound')

%% Save B-mode Images to HDF5
resultsDir = fullfile('Results_compounded');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

h5file = fullfile(resultsDir, [inputName '.h5']);

% Delete existing file to avoid appending conflicts
if exist(h5file, 'file')
    delete(h5file);
end

h5create(h5file, '/B_PW_single',  size(B_PW));
h5write( h5file, '/B_PW_single',  B_PW);

h5create(h5file, '/B_PW_multi',   size(B_MA));
h5write( h5file, '/B_PW_multi',   B_MA);

h5create(h5file, '/B_SA_compound', size(B_SA));
h5write( h5file, '/B_SA_compound', B_SA);

% Save axis vectors for reference
h5create(h5file, '/xi_cm', size(xi));
h5write( h5file, '/xi_cm', xi*1e2);

h5create(h5file, '/zi_cm', size(zi));
h5write( h5file, '/zi_cm', zi*1e2);

fprintf('Saved results to: %s\n', h5file);
end
