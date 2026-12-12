
#include <windows.h>
#include <d3dkmthk.h>

extern "C" __declspec(dllexport) int sample_gpu(HANDLE process, LONGLONG *output, int capacity) {
    D3DKMT_ENUMADAPTERS adapters{};
    if (D3DKMTEnumAdapters(&adapters) < 0) return -1;
    int count = 0;
    for (UINT i = 0; i < adapters.NumAdapters; ++i) {
        auto adapter = adapters.Adapters[i];
        D3DKMT_QUERYSTATISTICS query{};
        query.Type = D3DKMT_QUERYSTATISTICS_ADAPTER;
        query.AdapterLuid = adapter.AdapterLuid;
        int status = D3DKMTQueryStatistics(&query);
        if (status >= 0) {
            UINT nodes = query.QueryResult.AdapterInformation.NodeCount;
            for (UINT node = 0; node < nodes && count < capacity; ++node) {
                query = {};
                query.Type = D3DKMT_QUERYSTATISTICS_PROCESS_NODE;
                query.AdapterLuid = adapter.AdapterLuid;
                query.hProcess = process;
                query.QueryProcessNode.NodeId = node;
                status = D3DKMTQueryStatistics(&query);
                output[count++] = status < 0 ? -1 : query.QueryResult.ProcessNodeInformation.RunningTime.QuadPart;
            }
        }
        D3DKMT_CLOSEADAPTER close{};
        close.hAdapter = adapter.hAdapter;
        (void)D3DKMTCloseAdapter(&close);
    }
    return count;
}

extern "C" __declspec(dllexport) int sample_memory(HANDLE process, LONGLONG *output, int capacity) {
    D3DKMT_ENUMADAPTERS adapters{};
    if (D3DKMTEnumAdapters(&adapters) < 0) return -1;
    int count = 0;
    for (UINT i = 0; i < adapters.NumAdapters; ++i) {
        auto adapter = adapters.Adapters[i];
        for (UINT group = 0; group < 2 && count < capacity; ++group) {
            D3DKMT_QUERYVIDEOMEMORYINFO query{};
            query.hProcess = process;
            query.hAdapter = adapter.hAdapter;
            query.MemorySegmentGroup = group == 0 ? D3DKMT_MEMORY_SEGMENT_GROUP_LOCAL : D3DKMT_MEMORY_SEGMENT_GROUP_NON_LOCAL;
            auto status = D3DKMTQueryVideoMemoryInfo(&query);
            output[count++] = status < 0 ? -1 : static_cast<LONGLONG>(query.CurrentUsage);
        }
        D3DKMT_CLOSEADAPTER close{};
        close.hAdapter = adapter.hAdapter;
        (void)D3DKMTCloseAdapter(&close);
    }
    return count;
}
