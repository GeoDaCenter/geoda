// Exercise the installed application's native estimators on the open sample.
// This command is only registered for an explicitly opted-in test process.
#include <algorithm>
#include <memory>
#include <wx/wx.h>
#include "MCP/McpTools.h"
#include "Project.h"
#include "DataViewer/TableInterface.h"
#include "ShapeOperations/GalWeight.h"
#include "ShapeOperations/PolysToContigWeights.h"
#include "Regression/DiagnosticReport.h"

// Regression/smile2.cpp, the same entry points called by RegressionDlg.
bool spatialLagRegression(GalElement*, int, double*, int, double**, int,
                          DiagnosticReport*, bool, wxGauge*);
bool spatialErrorRegression(GalElement*, int, double*, int, double**, int,
                            DiagnosticReport*, bool, wxGauge*);

namespace {
constexpr int n = 77;

std::vector<double> column(TableInterface* table, const char* name)
{
    const int id = table->FindColId(name);
    if (id < 0) throw McpError(-32602, "Missing Chicago column");
    std::vector<double> values;
    std::vector<bool> missing;
    table->GetColData(id, 0, values, missing);
    if (values.size() != n || std::find(missing.begin(), missing.end(), true) != missing.end())
        throw McpError(-32602, "Incomplete Chicago sample");
    return values;
}

json_spirit::Value fit(TableInterface* table, GalElement* weights, bool lag)
{
    // Each fit needs its own writable columns, including the constant.
    std::vector<double> intercept(n, 1.0);
    auto y = column(table, "medinc");
    auto x1 = column(table, "unemprt");
    auto x2 = column(table, "lt_high");
    double* x[] = {intercept.data(), x1.data(), x2.data()};
    DiagnosticReport report(n, 4, true, true, lag ? 2 : 3);
    const auto estimate = lag ? spatialLagRegression : spatialErrorRegression;
    const bool ok = estimate(weights, n, y.data(), n, x, 3, &report, true, nullptr);
    // These outputs belong to the caller, separately from release_Var().
    delete[] report.GetResidual();
    delete[] report.GetPredError();
    delete[] report.GetYHAT();
    if (!ok) {
        report.release_Var();
        throw McpError(-32602, "Spatial ML fit failed");
    }
    using namespace json_spirit;
    Object result;
    // The lag report puts rho first. The error report puts lambda last.
    const char* names[] = {"constant", "unemprt", "lt_high", lag ? "rho" : "lambda"};
    for (int i = 0; i < 4; ++i) {
        const int j = lag ? (i + 1) % 4 : i;
        result.push_back(Pair(names[i], Value(report.GetCoefficient(j))));
        result.push_back(Pair(std::string("se_") + names[i], Value(report.GetStdError(j))));
    }
    result.push_back(Pair("log_likelihood", Value(report.GetLIK())));
    result.push_back(Pair("r_squared", Value(report.GetR2())));
    result.push_back(Pair("sigma2", Value(report.GetSIQ_SQ())));
    report.release_Var();
    return Value(result);
}
}

json_spirit::Value TestChicagoSpatial(const McpToolContext& ctx, const json_spirit::Object&)
{
    auto project = ctx.project;
    if (!project || project->GetProjectTitle() != "Chicago Community Areas" ||
        project->GetNumRecords() != n || !project->GetTableInt() ||
        project->main_data.records.size() != n)
        throw McpError(-32602, "Open the Chicago Community Areas sample first");

    std::unique_ptr<GalElement[]> queen(PolysToContigWeights(project->main_data, true));
    if (!queen) throw McpError(-32602, "Could not construct Chicago Queen weights");
    int links = 0;
    for (int i = 0; i < n; ++i) {
        if (!queen[i].Size()) throw McpError(-32602, "Unexpected Chicago isolate");
        links += queen[i].Size();
    }
    using namespace json_spirit;
    Object result;
    result.push_back(Pair("observations", Value(n)));
    result.push_back(Pair("links", Value(links)));
    result.push_back(Pair("lag", fit(project->GetTableInt(), queen.get(), true)));
    result.push_back(Pair("error", fit(project->GetTableInt(), queen.get(), false)));
    return Value(result);
}
