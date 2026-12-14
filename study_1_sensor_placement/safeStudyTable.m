function destination = safeStudyTable(rows,file)
% Un CSV aperto in Excel non deve interrompere o perdere un training.
destination=string(file);
[parent,~,~]=fileparts(file);
if ~isempty(parent)&&~isfolder(parent), mkdir(parent); end
try
    writetable(rows,file);
catch err
    [parent,name,extension]=fileparts(file);
    destination=fullfile(parent,name+"_"+string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))+extension);
    try
        writetable(rows,destination);
        warning('LiveStudy:LockedCSV','CSV bloccato (%s). Salvato in %s.',err.message,destination);
    catch
        destination="";
        warning('LiveStudy:CSV','CSV non salvato: %s. I MAT restano disponibili.',err.message);
    end
end
end
