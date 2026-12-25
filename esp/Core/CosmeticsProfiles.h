#pragma once
namespace CosmeticsProfiles {
struct Sig { unsigned long long rva; unsigned hash; };
inline const Sig THAPI[] = {
 {0xa10fefc,0x8498e763}, // domain_get
 {0xa10ff08,0x60caf932}, // domain_get_assemblies
 {0xa10f9a0,0xed39bb9d}, // assembly_get_image
 {0xa10f9d8,0x38514a95}, // class_from_name
 {0xa10fa10,0x9556af27}, // class_get_parent
 {0xa10fa04,0x4c948e98}, // class_get_method_from_name
 {0xa1103ac,0xaae8138a}, // object_get_class
 {0xa10f9f8,0x56cfb2ab}, // class_get_field_from_name
 {0xa110110,0x4ed32df4}, // field_get_value
 {0xa11011c,0x92a0b7fc}, // field_set_value
 {0xa11010c,0xb14824c2}, // field_get_type
 {0xa10fa80,0xe792a77e}, // class_from_type
 {0xa10fa20,0x6239a943}, // class_is_valuetype
 {0xa10fa3c,0x086c8b71}, // class_value_size
 {0xa1103b8,0xc9ef5b3d}, // object_new
 {0xa1103dc,0x677b1879}, // object_unbox
 {0xa110404,0xc0e49c1f}, // runtime_invoke
 {0xa110204,0x10089f3c}, // gchandle_new
 {0xa110248,0x635b6095}, // gchandle_get_target
 {0xa110294,0x7d6c8322}, // gchandle_free
 {0xa10f984,0xb7977ee2}, // array_length
 {0xa110108,0x42c9fa26}, // field_get_offset
 {0xa10fa88,0x12badf59}, // class_get_type
 {0xa110498,0xa230d555}, // type_get_object
 {0xa1102f4,0x326f8f9b}, // method_get_param
 {0xa10f9fc,0xb733297a}, // class_get_methods
 {0xa10f9c4,0x9581eacf}, // class_is_assignable_from
 {0xa1102e4,0x515de423}, // method_is_generic
 {0xa10fa08,0x3c0d7146}, // class_get_name
 {0xa1102e0,0x43b5eb3a}, // method_get_name
 {0xa1102f0,0xf8793be1}, // method_get_param_count
};
inline const Sig THLate[] = {
 {0x5a9a654,0xbb4ca148}, // COW.MatchGame
 {0x635594c,0x7b5dbd81}, // COW.GamePlay.MNDPBJMLABJ
 {0x63706cc,0xe1f9e62f}, // COW.GamePlay.PBKKDPJKIPB
 {0x63733ec,0xba521bf0}, // COW.GamePlay.JJBBNOCIAGD
 {0x6374918,0x72a7a250}, // COW.GamePlay.JBGLPKNEIAF
 {0x66e0a24,0x637915a1}, // COW.GamePlay.IJONELEIMJO
 {0x66f031c,0x02637161}, // COW.GamePlay.EHAKFOKGKAA
 {0x6b30edc,0xe34028c7}, // GCommon.BaseGame
};
inline const Sig VNAPI[] = {
 {0xa111b28,0x8498e763}, // domain_get
 {0xa111b34,0x60caf932}, // domain_get_assemblies
 {0xa1115cc,0xdf439be8}, // assembly_get_image
 {0xa111604,0x38514a95}, // class_from_name
 {0xa11163c,0xbb73ee35}, // class_get_parent
 {0xa111630,0xc7e39a20}, // class_get_method_from_name
 {0xa111fd8,0x53a1a5ff}, // object_get_class
 {0xa111624,0x8df223a7}, // class_get_field_from_name
 {0xa111d3c,0x4ed32df4}, // field_get_value
 {0xa111d48,0x92a0b7fc}, // field_set_value
 {0xa111d38,0x9c219bf8}, // field_get_type
 {0xa1116ac,0xe792a77e}, // class_from_type
 {0xa11164c,0x6239a943}, // class_is_valuetype
 {0xa111668,0x086c8b71}, // class_value_size
 {0xa111fe4,0x0ec6d671}, // object_new
 {0xa112008,0x677b1879}, // object_unbox
 {0xa112030,0xedb45496}, // runtime_invoke
 {0xa111e30,0x10089f3c}, // gchandle_new
 {0xa111e74,0x0ba18555}, // gchandle_get_target
 {0xa111ec0,0x7d6c8322}, // gchandle_free
 {0xa1115b0,0xf923dcf1}, // array_length
 {0xa111d34,0xca7617dc}, // field_get_offset
 {0xa1116b4,0x12badf59}, // class_get_type
 {0xa1120c4,0xa230d555}, // type_get_object
 {0xa111f20,0xc588e86b}, // method_get_param
 {0xa111628,0x7eed3396}, // class_get_methods
 {0xa1115f0,0x9581eacf}, // class_is_assignable_from
 {0xa111f10,0xebf0ecfb}, // method_is_generic
 {0xa111634,0x91d2ed6a}, // class_get_name
 {0xa111f0c,0xf96265ac}, // method_get_name
 {0xa111f1c,0x9692bd59}, // method_get_param_count
};
inline const Sig VNLate[] = {
 {0x5a9c144,0xa0112481}, // COW.MatchGame
 {0x6357414,0x6ce8ddfd}, // COW.GamePlay.MNDPBJMLABJ
 {0x6372194,0x5d1bb3c3}, // COW.GamePlay.PBKKDPJKIPB
 {0x6374eb4,0x53ffb334}, // COW.GamePlay.JJBBNOCIAGD
 {0x63763e0,0xb53b3174}, // COW.GamePlay.JBGLPKNEIAF
 {0x66e24f8,0x637915a1}, // COW.GamePlay.IJONELEIMJO
 {0x66f1df0,0x04f54cd4}, // COW.GamePlay.EHAKFOKGKAA
 {0x6b32940,0xe34028c7}, // GCommon.BaseGame
};
}
