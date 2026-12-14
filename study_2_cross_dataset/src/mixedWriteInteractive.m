function mixedWriteInteractive(output)
template=fullfile(fileparts(mfilename('fullpath')),'mixed_interactive_template.html');
qrsAuditWrite(fullfile(output,'SIGNALI_INTERATTIVI.html'),string(fileread(template)));
end
