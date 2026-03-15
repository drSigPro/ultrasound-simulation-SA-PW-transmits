%% Synthetic Aperture + Planewave Ultrasound Simulation using MUST
% Required: MUST toolbox installed (https://www.creatis.insa-lyon.fr/site7/en/MUST)
% Fixed version: corrects TXDelay in das() for SA and resets TXapodization for PW
% Author: Mahesh Raveendranatha Panicker (drsigpro@gmail.com)

clear
clc
close all


rootDir = 'ReferenceImages';

files = dir(fullfile(rootDir,'**','*.png'));
fileList = fullfile({files.folder},{files.name});

n_PW = 3; % Number of planewaves 
n_SA = 3; % Number of SA_transmits.

for ii = 1:length(fileList)
    ii
    SA_PW_DatasetGeneration(fileList{ii},n_PW,n_SA)
end