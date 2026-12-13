/* oom.h の main の付け替えを、実行役の main を避ける #undef main のあとでもう一度かける（ガードなし） */
#ifdef HK_OOM_ACTIVE
#undef main
#define main hk_oom_test_main
#endif
