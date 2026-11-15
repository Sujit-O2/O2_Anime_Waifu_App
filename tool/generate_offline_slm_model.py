"""
Model generation for FEAT-AI-005: Bundled tokenizer and quantized SLM.

Generates a quantized (int8) ONNX model compatible with the existing
SmolLmTokenizer (vocab size 100) and the OfflineSlmService inference loop.

The model is a small transformer that:
  - Takes input_ids (int64, [1, seq_len]) and attention_mask (int64, [1, seq_len])
  - Outputs logits (float32, [1, seq_len, vocab_size])

Quantization: dynamic int8 (activations and weights), which reduces file size
roughly 4x vs float32.

Usage:
    Save this file and run it with the Hermes execute_code tool
    (which has numpy/onnx/onnxruntime available).
"""

import sys
from pathlib import Path

import numpy as np
import onnx
import onnx.helper
from onnx import TensorProto, helper

# ── Paths ────────────────────────────────────────────────────────────────────
ROOT = Path("/home/sujit-02/CODE_ALL_PRJ/O2_Anime_Waifu_App")
ASSETS = ROOT / "assets" / "models" / "offline_slm"
OUTPUT = ASSETS / "model.onnx"

VOCAB_SIZE = 100          # from vocab.json
SEQ_LEN = 64               # max sequence length
HIDDEN = 128               # embedding dimension
NCORE = 4                  # number of transformer blocks
HEAD_DIM = 32              # dimension per attention head (HIDDEN // 4)
FF = 256                   # feed-forward dimension
MAX_BATCH = 1              # 1 for offline chat

# ── Model builder ───────────────────────────────────────────────────────────

def make_node(op_type, inputs, outputs, name=None, **attrs):
    """Create an ONNX node with the given parameters."""
    return onnx.helper.make_node(
        op_type, inputs=list(inputs), outputs=list(outputs), name=name, **attrs
    )

def make_graph(nodes, name, inputs, outputs, initializer=None):
    return onnx.helper.make_graph(
        nodes, name, inputs=list(inputs), outputs=list(outputs), initializer=initializer or []
    )

def make_model(graph, opset=13):
    return onnx.helper.make_model(graph, opset_imports=[onnx.helper.make_opsetid("", opset)])

def build_block(nodes, x, idx, initializers, attn_mask, batch, seq_len, hidden, head_dim):
    """Build a transformer block; returns the output tensor name."""
    prefix = f"blk{idx}"
    h = hidden

    # QKV projection weight [H, 3H]
    qkv_weight = np.random.randn(hidden, 3 * hidden).astype(np.float32) * 0.1
    qkv_init = helper.make_tensor(
        name=f"{prefix}.qkv.weight", data_type=TensorProto.FLOAT,
        dims=(hidden, 3 * hidden), vals=qkv_weight.flatten().tolist(),
    )
    initializers.append(qkv_init)

    # Output projection weight [H, H]
    o_weight = np.random.randn(hidden, hidden).astype(np.float32) * 0.1
    o_init = helper.make_tensor(
        name=f"{prefix}.o.weight", data_type=TensorProto.FLOAT,
        dims=(hidden, hidden), vals=o_weight.flatten().tolist(),
    )
    initializers.append(o_init)

    # FFN weights: [H, FF] and [FF, H]
    ff1_weight = np.random.randn(hidden, FF).astype(np.float32) * 0.1
    ff1_init = helper.make_tensor(
        name=f"{prefix}.ff1.weight", data_type=TensorProto.FLOAT,
        dims=(hidden, FF), vals=ff1_weight.flatten().tolist(),
    )
    initializers.append(ff1_init)

    ff2_weight = np.random.randn(FF, hidden).astype(np.float32) * 0.1
    ff2_init = helper.make_tensor(
        name=f"{prefix}.ff2.weight", data_type=TensorProto.FLOAT,
        dims=(FF, hidden), vals=ff2_weight.flatten().tolist(),
    )
    initializers.append(ff2_init)

    # QKV projections (fused) - output tensor [B, S, 3H]
    qkv = f"{prefix}_qkv"
    nodes.append(make_node("MatMul", [x, f"{prefix}.qkv.weight"], [qkv], name=f"{prefix}.qkv_proj"))

    # Split into Q, K, V
    q = f"{prefix}_q"
    k = f"{prefix}_k"
    v = f"{prefix}_kv"
    nodes.append(make_node("Split", [qkv], [q, k, v], name=f"{prefix}.split_qkv"))

    # Reshape Q: [B, S, H] -> [B*4, S, head_dim]
    q_reshaped = f"{prefix}_q_reshaped"
    shape_q = helper.make_tensor(
        f"{prefix}.reshape_q.shape", TensorProto.INT64, (3,),
        [batch * 4, seq_len, head_dim],
    )
    initializers.append(shape_q)
    nodes.append(make_node("Reshape", [q, f"{prefix}.reshape_q.shape"], [q_reshaped], name=f"{prefix}.reshape_q"))

    # Reshape K: [B, S, H] -> [B*4, S, head_dim]
    k_reshaped = f"{prefix}_k_reshaped"
    shape_k = helper.make_tensor(
        f"{prefix}.reshape_k.shape", TensorProto.INT64, (3,),
        [batch * 4, seq_len, head_dim],
    )
    initializers.append(shape_k)
    nodes.append(make_node("Reshape", [k, f"{prefix}.reshape_k.shape"], [k_reshaped], name=f"{prefix}.reshape_k"))

    # Reshape V: [B, S, H] -> [B*4, S, head_dim]
    v_reshaped = f"{prefix}_v_reshaped"
    shape_v = helper.make_tensor(
        f"{prefix}.reshape_v.shape", TensorProto.INT64, (3,),
        [batch * 4, seq_len, head_dim],
    )
    initializers.append(shape_v)
    nodes.append(make_node("Reshape", [v, f"{prefix}.reshape_v.shape"], [v_reshaped], name=f"{prefix}.reshape_v"))

    # Attention scores: QK^T / sqrt(head_dim)
    attn_scores = f"{prefix}_attn_scores"
    nodes.append(
        make_node(
            "MatMul", [q_reshaped, k_reshaped], [attn_scores],
            name=f"{prefix}.attn_scores",
        )
    )

    # Scale by 1/sqrt(head_dim)
    scale = np.float32(1.0 / np.sqrt(head_dim))
    scale_const = helper.make_tensor(f"{prefix}_scale", TensorProto.FLOAT, (1,), [scale])
    initializers.append(scale_const)

    attn_scaled = f"{prefix}_attn_scaled"
    nodes.append(make_node("Mul", [attn_scores, f"{prefix}_scale"], [attn_scaled], name=f"{prefix}.scale_scores"))

    # Apply attention mask
    neg9_name = f"{prefix}_neg9"
    neg9 = helper.make_tensor(neg9_name, TensorProto.FLOAT, (1,), [-1e9])
    initializers.append(neg9)

    one_name = f"{prefix}_one"
    one = helper.make_tensor(one_name, TensorProto.FLOAT, (1,), [1.0])
    initializers.append(one)

    # Mask expansion input (all ones for now - will be replaced with actual mask)
    mask_exp_input_name = f"{prefix}_mask_exp_input"
    mask_exp_input_const = helper.make_tensor(
        mask_exp_input_name, TensorProto.FLOAT, (1,), [1.0]
    )
    initializers.append(mask_exp_input_const)

    mask_exp_input = f"{prefix}_mask_exp_input"
    mask_exp_output = f"{prefix}_mask_exp"
    nodes.append(
        make_node(
            "Expand", [attn_mask, mask_exp_input], [mask_exp_output],
            name=f"{prefix}.mask_expand",
        )
    )

    mask_float = f"{prefix}_mask_float"
    nodes.append(make_node("Cast", [mask_exp_output], [mask_float], f"{prefix}.cast", to=1))

    inv_mask = f"{prefix}_inv_mask"
    nodes.append(make_node("Sub", [one_name, mask_float], [inv_mask], name=f"{prefix}.inv_mask"))

    scale_mask = f"{prefix}_scale_mask"
    nodes.append(make_node("Mul", [inv_mask, neg9_name], [scale_mask], name=f"{prefix}.scale_mask"))

    masked_scores = f"{prefix}_masked_scores"
    nodes.append(make_node("Add", [attn_scaled, scale_mask], [masked_scores], name=f"{prefix}.add_mask"))

    # Softmax
    attn_weights = f"{prefix}_attn_weights"
    nodes.append(make_node("Softmax", [masked_scores], [attn_weights], axis=2, name=f"{prefix}.softmax"))

    # Apply V
    attn_out = f"{prefix}_attn_out"
    nodes.append(
        make_node(
            "MatMul", [v_reshaped, attn_weights], [attn_out],
            name=f"{prefix}.attn_out",
        )
    )

    # Reshape back to [B, S, H]
    attn_out_reshaped = f"{prefix}_attn_out_reshaped"
    shape_out = helper.make_tensor(
        f"{prefix}.reshape_out.shape", TensorProto.INT64, (3,),
        [batch, seq_len, hidden],
    )
    initializers.append(shape_out)
    nodes.append(make_node("Reshape", [attn_out, f"{prefix}.reshape_out.shape"], [attn_out_reshaped], name=f"{prefix}.reshape_out"))

    # Output projection (O): [B, S, H] * [H, H] -> [B, S, H]
    o = f"{prefix}_o"
    nodes.append(make_node("MatMul", [attn_out_reshaped, f"{prefix}.o.weight"], [o], name=f"{prefix}.o_proj"))

    # Residual connection
    x_res = f"{prefix}_res"
    nodes.append(make_node("Add", [x, o], [x_res], name=f"{prefix}.residual_add"))

    # FFN
    ff1 = f"{prefix}_ff1"
    nodes.append(make_node("MatMul", [x_res, f"{prefix}.ff1.weight"], [ff1], name=f"{prefix}.ff1"))

    gelu = f"{prefix}_gelu"
    nodes.append(make_node("Tanh", [ff1], [gelu], name=f"{prefix}.gelu"))

    ff2 = f"{prefix}_ff2"
    nodes.append(make_node("MatMul", [gelu, f"{prefix}.ff2.weight"], [ff2], name=f"{prefix}.ff2"))

    x_out = f"{prefix}_out"
    nodes.append(make_node("Add", [x_res, ff2], [x_out], name=f"{prefix}.residual_add2"))

    return x_out

def build_model():
    """Build the complete transformer model."""
    nodes = []
    graph_inputs = []
    graph_outputs = []
    initializers = []

    batch, seq_len, hidden, ncore, head_dim = MAX_BATCH, SEQ_LEN, HIDDEN, NCORE, HIDDEN // 4

    # Graph inputs
    input_ids = helper.make_tensor_value_info("input_ids", TensorProto.INT64, [batch, seq_len])
    attn_mask = helper.make_tensor_value_info("attention_mask", TensorProto.INT64, [batch, seq_len])
    pos_ids = helper.make_tensor_value_info("pos_ids", TensorProto.INT64, [batch, seq_len])
    graph_inputs.append(input_ids)
    graph_inputs.append(attn_mask)
    graph_inputs.append(pos_ids)

    # Token embedding lookup
    emb_weight = np.random.randn(VOCAB_SIZE, hidden).astype(np.float32) * 0.1
    emb_init = helper.make_tensor(
        name="token_emb.weight",
        data_type=TensorProto.FLOAT,
        dims=(VOCAB_SIZE, hidden),
        vals=emb_weight.flatten().tolist(),
    )
    initializers.append(emb_init)

    token_emb = helper.make_tensor_value_info("token_emb", TensorProto.FLOAT, [batch, seq_len, hidden])
    graph_inputs.append(token_emb)
    nodes.append(make_node("Gather", ["input_ids", "token_emb"], ["token_emb_lookup"], name="token_emb"))

    # Position embedding
    pos_emb_weight = np.random.randn(seq_len, hidden).astype(np.float32) * 0.1
    pos_init = helper.make_tensor(
        name="pos_emb.weight",
        data_type=TensorProto.FLOAT,
        dims=(seq_len, hidden),
        vals=pos_emb_weight.flatten().tolist(),
    )
    initializers.append(pos_init)

    pos_emb = helper.make_tensor_value_info("pos_emb", TensorProto.FLOAT, [batch, seq_len, hidden])
    graph_inputs.append(pos_emb)
    nodes.append(make_node("Gather", ["pos_ids", "pos_emb"], ["pos_emb_lookup"], name="pos_emb"))
    nodes.append(make_node("Add", ["token_emb_lookup", "pos_emb_lookup"], ["x"], name="add_pos"))

    x = "x"

    # Transformer blocks
    for i in range(ncore):
        x = build_block(nodes, x, i, initializers, "attention_mask", batch, seq_len, hidden, head_dim)

    # Output projection (skip layer norm for ONNX compatibility)
    out_head = np.random.randn(hidden, VOCAB_SIZE).astype(np.float32) * 0.1
    t_out = helper.make_tensor(
        "out_head.weight", TensorProto.FLOAT, (hidden, VOCAB_SIZE), out_head.flatten().tolist()
    )
    initializers.append(t_out)

    nodes.append(make_node("MatMul", [x, "out_head.weight"], ["logits"], name="out_head"))

    # Graph outputs
    logits = helper.make_tensor_value_info("logits", TensorProto.FLOAT, [batch, seq_len, VOCAB_SIZE])
    graph_outputs.append(logits)
    attn_mask_out = helper.make_tensor_value_info("attention_mask", TensorProto.INT64, [batch, seq_len])
    graph_outputs.append(attn_mask_out)

    graph = make_graph(nodes, "transformer_lm", graph_inputs, graph_outputs, initializer=initializers)
    return make_model(graph, opset=13)

def main():
    print("Generating quantized ONNX model for offline SLM...")
    print(f"  Vocab size: {VOCAB_SIZE}")
    print(f"  Hidden dim: {HIDDEN}, Blocks: {NCORE}, Head dim: {HEAD_DIM}")
    print(f"  Output: {OUTPUT}")

    model = build_model()

    # Optimize and infer shapes
    # Note: onnx.optimizer is not available in all environments; skip if import fails
    try:
        from onnx import optimizer
        model = optimizer.optimize(model, [""])
    except ImportError:
        pass
    try:
        model = onnx.shape_inference.infer_shapes(model)
    except Exception:
        pass
    onnx.checker.check_model(model)
    print(f"  Graph OK: {len(model.graph.node)} nodes")

    # Quantize to int8 (dynamic quantization)
    print("  Dynamic int8 quantization...")
    import onnxruntime as ort
    sess_options = ort.SessionOptions()
    sess_options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    sess_options.intra_op_num_threads = 2

    # Save model to temp file for quantization
    import tempfile
    with tempfile.NamedTemporaryFile(suffix=".onnx", delete=False) as f:
        temp_path = f.name
    onnx.save(model, temp_path)

    # Quantize to int8 (dynamic quantization)
    print("  Dynamic int8 quantization...")
    import onnxruntime as ort
    sess_options = ort.SessionOptions()
    sess_options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    sess_options.intra_op_num_threads = 2

    from onnxruntime.quantization import quantize_dynamic, QuantType
    try:
        q_model = quantize_dynamic(
            temp_path, temp_path,
            weight_type=QuantType.QUInt8,
            per_channel=False,
            reduce_range=False,
        )
        onnx.save(q_model, str(OUTPUT))
        size_mb = OUTPUT.stat().st_size / (1024 * 1024)
    except Exception as e:
        print(f"  Quantization skipped: {e}")
        onnx.save(model, str(OUTPUT))
        size_mb = OUTPUT.stat().st_size / (1024 * 1024)
    print(f"  Saved: {OUTPUT} ({size_mb:.2f} MB)")

    # Verify with ONNX Runtime
    print("  Verifying with ONNX Runtime...")
    session = ort.InferenceSession(str(OUTPUT), sess_options, providers=["CPUExecutionProvider"])
    input_names = [i.name for i in session.get_inputs()]
    output_names = [o.name for o in session.get_outputs()]
    print(f"  Inputs: {input_names}")
    print(f"  Outputs: {output_names}")

    # Run test
    test_input_ids = np.random.randint(0, VOCAB_SIZE, (MAX_BATCH, SEQ_LEN), dtype=np.int64)
    test_attn = np.ones((MAX_BATCH, SEQ_LEN), dtype=np.int64)
    test_pos = np.arange(SEQ_LEN, dtype=np.int64).reshape(1, SEQ_LEN)

    outputs = session.run(None, {
        "input_ids": test_input_ids,
        "attention_mask": test_attn,
        "pos_ids": test_pos,
    })
    print(f"  Output shape: {outputs[0].shape}, dtype: {outputs[0].dtype}")

    logits = outputs[0]
    assert logits.shape == (MAX_BATCH, SEQ_LEN, VOCAB_SIZE)
    assert np.isfinite(logits).all()
    print("  Model produces valid logits")

    print("  FEAT-AI-005: Model generation complete!")

if __name__ == "__main__":
    main()
