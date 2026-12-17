"""Run the portable XCTest subset with the installed macOS SDK."""
import argparse
import subprocess
import tempfile
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--repeat", type=int, default=1)
parser.add_argument("--language", choices=["ru", "en"])
options = parser.parse_args()
if options.repeat < 1:
    parser.error("--repeat must be positive")

root = Path(__file__).resolve().parents[1]
sources = """
SharedContentCounter ShallowCount AccountIndexDataSource AdminSession Anniversary AnniversaryCenter AnniversaryKind
AppLanguage AppSettings ApprovalUpdates AudioFileCopier AuthDataSource AuthRepository
AuthRepositoryImpl AuthUser CachedLoader CandleState CandlesLocalDataSource CandlesRemoteDataSource
CandlesRepository CandlesRepositoryImpl Coordinates DatabaseNodes DraftMediaStore
EditVersion FavoriteAnniversaryScheduler FavoritesLocalDataSource FavoritesLocalDataSourceImpl
FavoritesRemoteDataSource FavoritesRepository FavoritesRepositoryImpl Feedback FeedbackDataSource
FeedbackDraft FeedbackDto FeedbackDto+Domain FeedbackRepository FeedbackRepositoryImpl
FeedbackStatusValues FeedbackType FirebaseKeyValidator GoogleAccountDataSource GoogleSignInResult
IsoDate KeyedDecodingContainer+Lenient L10n LatinProfanityDetector LossyElement
MaskedWords MediaRepository ModerationDataSource ModerationRepository ModerationRepositoryImpl
ModerationStatus MyRequest MyRequestsDataSource MyRequestsRepository RequestsState MyRequestsRepositoryImpl
PendingReviews PreferencesStore ProfanityDetector ReminderNotifications RequestKind
RequestStatus RequestsSeenLocalDataSource Reward RewardCount RewardsParser ScaledSize
SettingsRepository SettingsRepositoryImpl SignInResult StopSources String+Blank
Submission SubmissionApproval SubmissionDto SubmissionDto+Domain SubmissionStatusValues
TextScale ThemeMode TourProgressRepository TourProgressRepositoryImpl TourStopKey
Veteran Veteran+Anniversaries VeteranAliasSource VeteranInfoFormat
VeteranKeys VeteranLink VeteranTranslation VeteransDataSource VeteransRepository
VeteransRepositoryImpl VisitorAccount VisitorAccountRepository VisitorAccountRepositoryImpl
YandexDiskDataSource YandexImage
FakeModerationDataSource FakeVeteransRepository FakeAccountIndexDataSource FakeAuthDataSource
FakeFeedbackDataSource Publisher+FirstValue
""".split()
tests = """
ContentCountTests ApprovalUpdatesTests AuditRegressionTests AuditSessionTests AuditStorageTests AuthRepositoryImplTests
CandlesRepositoryImplTests DraftMediaTests EditVersionTests FeedbackRepositoryImplTests
IsoDateTests ModerationRepositoryImplTests PendingReviewsTests ProfanityDetectorTests
ReminderAuditTests RewardsParserTests ScaledSizeTests SettingsRepositoryImplTests
StopSourcesTests VeteranAnniversariesTests VeteranLinkTests VeteransRepositoryImplTests
""".split()

dev = Path(subprocess.check_output(["xcrun", "--sdk", "macosx", "--show-sdk-platform-path"], text=True).strip()) / "Developer"
frameworks = str(dev / "Library/Frameworks")
libraries = str(dev / "usr/lib")
files = {path.stem: path for folder in ("OurMemory", "OurMemoryTests") for path in (root / folder).rglob("*.swift")}
with tempfile.TemporaryDirectory() as work:
    main = Path(work) / "main.swift"
    executable = Path(work) / "audit"
    with main.open("w") as output:
        for name in sources + tests:
            print(files[name].read_text().replace("@testable import OurMemory", ""), file=output)
        print('let suite = XCTestSuite(name: "Audit")', file=output)
        for test in tests:
            print(f"suite.addTest({test}.defaultTestSuite)", file=output)
        print("suite.run()", file=output)
        print("exit(suite.testRun?.hasSucceeded == true ? 0 : 1)", file=output)
    subprocess.run(["xcrun", "swiftc", "-module-cache-path", str(Path(work) / "modules"),
                    "-swift-version", "5", "-default-isolation", "MainActor",
                    "-I", libraries, "-L", libraries, "-F", frameworks,
                    "-Xlinker", "-rpath", "-Xlinker", libraries, "-Xlinker", "-rpath", "-Xlinker", frameworks,
                    str(main), "-o", str(executable)], check=True)
    args = ["-AppleLanguages", f"({options.language})"] if options.language else []
    for _ in range(options.repeat):
        subprocess.run([executable, *args], check=True)
