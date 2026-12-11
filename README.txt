Experimental Odin bindings for Shokado.
Made with odin-c-bindgen.

There's some awkwardness currently: the library has two parts in it: bento and shokado,
each part has its own set of type/macros/function prefixes, but odin-c-bindgen supports only one,
so for now we strip the shokado ones (SKD/SKD_/skd_) and leaving bento ones (BTO/BTO_/bto_) alone,
meaning that you'd do `shokado.bto_parse` instead of some just `bto.parse`. On the other hand maybe it's fine?

There are currently more issues with bindgen'd bindings that I'll take a look at, but hey, the sample compiles and runs!