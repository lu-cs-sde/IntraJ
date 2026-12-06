#! /bin/bash

if [[ x$1 == x ]]; then
    echo "Usage: $0 <intrajace-version-tag> [comma-separated-extra-flags]"
    exit 1
fi

VTAG=$1

EXTRA_FLAGS=""
if [[ x$2 != x ]]; then
    EXTRA_FLAGS="-PjastAddOptions=$2"
    echo "Extra options: ${EXTRA_FLAGS}"
fi

function mv_with_name_from_props() {
    JARFILE=$1
    TEMPFILE=$(mktemp)
    java -jar ${JARFILE} -buildinfo > ${TEMPFILE}
    EV=$(awk '/JastAdd2-cfg[\t ]+circularEvaluator/ {print $3}' < ${TEMPFILE})
    AIT=$(awk '/JastAdd2-cfg[\t ]+attributeIndexType/ {print $3}' < ${TEMPFILE})
    PDC=$(awk '/JastAdd2-cfg[\t ]+pendingDependenciesCounting/ {print ($3 == "true")}' < ${TEMPFILE})
    CC=$(awk '/JastAdd2-cfg[\t ]+cacheCycle/ {print ($3 == "true")}' < ${TEMPFILE})
    DNC=$(awk '/JastAdd2-cfg[\t ]+dnc/ {print ($3 == "true")}' < ${TEMPFILE})
    BC=$(awk '/JastAdd2-cfg[\t ]+boxedCaches/ {print ($3 == "true")}' < ${TEMPFILE})
    if [[ x${EV} == xTarjanOnStack ]]; then
        EV="${EV}_${AIT}"
    fi
    OUTJAR=intrajace-${VTAG}-${EV}-DNC${DNC}-CC${CC}-PDC${PDC}-BC${BC}.jar
    cp ${JARFILE} ${OUTJAR}
    printf "==== created: \033[32m%s\033[0m\n" ${OUTJAR}
    mv ${JARFILE} ${OUTJAR}
    rm ${TEMPFILE}
}

# DNC variants
for e in RelaxedStacked TarjanOnStack; do
    for c in true false; do
        for p in "" "-PpendingDependenciesCounting=true"; do
            echo BUILD: ./gradlew clean jar -PcircularEvaluator=${e} -PcacheCycle=${c} $p test
            ./gradlew clean jar ${EXTRA_FLAGS} -PcircularEvaluator=${e} -PcacheCycle=${c} $p test || exit 1
            mv_with_name_from_props intraj.jar
        done
    done
done
# non-DNC variants
for e in BasicStacked TarjanOnStack; do
    for c in true false; do
        for p in "" "-PpendingDependenciesCounting=true"; do
            echo BUILD: ./gradlew clean jar -PnoDNC=true -PcircularEvaluator=${e} -PcacheCycle=${c} $p test
            ./gradlew clean jar ${EXTRA_FLAGS} -PnoDNC=true -PcircularEvaluator=${e} -PcacheCycle=${c} $p test || exit 1
            mv_with_name_from_props intraj.jar
        done
    done
done
