// Minimal program built against an installed PDAL by
// scripts/ci/linux/consumer.sh. It only checks that the public headers
// compile and that the library links and runs.

#include <iostream>

#include <pdal/PointTable.hpp>
#include <pdal/StageFactory.hpp>
#include <pdal/pdal_config.hpp>

int main()
{
    std::cout << "PDAL " << pdal::Config::fullVersionString() << std::endl;

    pdal::PointTable table;
    pdal::StageFactory factory;
    if (!factory.createStage("filters.range"))
    {
        std::cerr << "Could not create filters.range" << std::endl;
        return 1;
    }
    return 0;
}
