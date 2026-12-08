#include <stdlib.h>
#include "ruby.h"
#include "trixer_go.h"

static VALUE copy_result(VALUE result)
{
    return rb_utf8_str_new_cstr((const char *)result);
}

static VALUE call_go(VALUE self, VALUE operation, VALUE payload)
{
    char *operation_name = StringValueCStr(operation);
    char *input = StringValueCStr(payload);
    char *output = TrixerCall(operation_name, input);
    RB_GC_GUARD(operation);
    RB_GC_GUARD(payload);

    if (output == NULL) {
        rb_raise(rb_eRuntimeError, "Invalid request to Trixer's Go extension");
    }

    int state;
    VALUE result = rb_protect(copy_result, (VALUE)output, &state);
    free(output);
    if (state) {
        rb_jump_tag(state);
    }
    return result;
}

RUBY_FUNC_EXPORTED void Init_trixer_native(void)
{
    VALUE trixer = rb_define_module("Trixer");
    VALUE native = rb_define_module_under(trixer, "Native");
    rb_define_singleton_method(native, "call_go", call_go, 2);
}
