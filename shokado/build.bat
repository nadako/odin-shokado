cl /nologo /c /Z7 /std:c11 /DBENTO_IMPLEMENTATION /wd4116 /Tcbento.h /Fo || exit /b 1
lib /nologo /out:shokado.lib bento.obj || exit /b 1
del bento.obj
