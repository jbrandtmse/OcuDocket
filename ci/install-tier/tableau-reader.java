import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * The client of the install tier's Tableau case (ci/install-tier/tableau.sh): the JDBC driver that Tableau uses, from the instance's
 * own image. Arguments: host, port, account, and a mode, login, read or workbook. The account's password is the first line of standard input;
 * it is never an argument and is never printed. It prints only counts, SQL codes, supplier ids and names and sales order ids, one line each:
 *   login ok | login refused <code>
 *   count <view> <rows>               each of the three views, read
 *   late <supplier> <rows>            LateShipments grouped by supplier
 *   stake <supplier> <rows>           OrdersAtStake grouped by supplier
 *   refused <label> <sqlcode>         a statement that the account may not run and the SQLCODE the instance answers (negative)
 *   allowed <label>                   a statement that the account may not run and that ran
 * The mode workbook runs the two queries that the worksheets of bi/tableau/OcuDocket.twb imply (LATE_TABLE and STAKE_TABLE below;
 * python/tests/test_tableau_workbook.py ties them to the worksheets), once for each row of the Suppliers view with the name bound
 * as the parameter, and the same two queries with the ordinal GROUP BY (LATE_ORDINAL and STAKE_ORDINAL), and prints:
 *   workbook name <SupplierId> <SupplierName>
 *   workbook late <SupplierId> <rows> <sum of DaysLate>
 *   workbook stake <SupplierId> <rows> <SalesOrderIds, sorted, space-separated>
 *   workbook ordinal <SupplierId> <late rows> <stake rows>   the rows of the ordinal form of each statement
 *   workbook none <late rows> <stake rows>      for a name that no supplier has
 *   workbook all <LateShipments rows> <OrdersAtStake rows>
 *   workbook failed <label> <sqlcode>           a statement that failed (negative SQLCODE); the label is suppliers, late, stake,
 *                                                ordinal-late, ordinal-stake, none-late, none-stake or all
 * Every statement is constant text.
 */
public class TableauReader {
    // The worksheets' queries: the shown fields from the worksheet's own view (no join), the picked supplier's name bound as the
    // parameter against the view's own SupplierName, grouped by every shown field (a table of dimensions only). Constant text.
    static final String LATE_TABLE = "SELECT ls.ShipmentId, ls.ExpectedDate, ls.ActualDate, ls.DaysLate FROM OcuDocket_BI_Tableau.LateShipments ls WHERE ls.SupplierName = ? GROUP BY ls.ShipmentId, ls.ExpectedDate, ls.ActualDate, ls.DaysLate";
    static final String STAKE_TABLE = "SELECT os.SalesOrderId, os.CustomerId, os.RequestedShipDate FROM OcuDocket_BI_Tableau.OrdersAtStake os WHERE os.SupplierName = ? GROUP BY os.SalesOrderId, os.CustomerId, os.RequestedShipDate";
    // The same statements grouped by position, the form that the workbook's customization keeps Tableau from writing: IRIS reads
    // GROUP BY 1 as a constant and answers one row.
    static final String LATE_ORDINAL = "SELECT ls.ShipmentId, ls.ExpectedDate, ls.ActualDate, ls.DaysLate FROM OcuDocket_BI_Tableau.LateShipments ls WHERE ls.SupplierName = ? GROUP BY 1, 2, 3, 4";
    static final String STAKE_ORDINAL = "SELECT os.SalesOrderId, os.CustomerId, os.RequestedShipDate FROM OcuDocket_BI_Tableau.OrdersAtStake os WHERE os.SupplierName = ? GROUP BY 1, 2, 3";

    public static void main(String[] args) throws Exception {
        String url = "jdbc:IRIS://" + args[0] + ":" + args[1] + "/SC";
        String password = new BufferedReader(new InputStreamReader(System.in)).readLine();
        Connection connection;
        try {
            connection = DriverManager.getConnection(url, args[2], password);
        } catch (SQLException e) {
            System.out.println("login refused " + e.getErrorCode());
            return;
        }
        System.out.println("login ok");
        if (args[3].equals("workbook")) {
            workbook(connection);
            connection.close();
            return;
        }
        if (!args[3].equals("read")) {
            connection.close();
            return;
        }
        count(connection, "Suppliers", "SELECT COUNT(*) FROM OcuDocket_BI_Tableau.Suppliers");
        count(connection, "LateShipments", "SELECT COUNT(*) FROM OcuDocket_BI_Tableau.LateShipments");
        count(connection, "OrdersAtStake", "SELECT COUNT(*) FROM OcuDocket_BI_Tableau.OrdersAtStake");
        grouped(connection, "late", "SELECT SupplierId, COUNT(*) FROM OcuDocket_BI_Tableau.LateShipments GROUP BY SupplierId");
        grouped(connection, "stake", "SELECT SupplierId, COUNT(*) FROM OcuDocket_BI_Tableau.OrdersAtStake GROUP BY SupplierId");
        refuse(connection, "insert-view", "INSERT INTO OcuDocket_BI_Tableau.LateShipments (SupplierId) VALUES ('none')");
        refuse(connection, "update-view", "UPDATE OcuDocket_BI_Tableau.LateShipments SET SupplierId = 'none' WHERE ShipmentId = 'none'");
        refuse(connection, "delete-view", "DELETE FROM OcuDocket_BI_Tableau.LateShipments WHERE ShipmentId = 'none'");
        refuse(connection, "insert-table", "INSERT INTO SC_Data.Supplier (uid, name) VALUES ('none', 'none')");
        refuse(connection, "update-table", "UPDATE SC_Data.Supplier SET name = 'none' WHERE uid = 'none'");
        refuse(connection, "delete-table", "DELETE FROM SC_Data.Supplier WHERE uid = 'none'");
        refuse(connection, "select-shipments", "SELECT COUNT(*) FROM SC_Data.SupplyShipment");
        refuse(connection, "select-orders", "SELECT COUNT(*) FROM SC_Data.PurchaseOrder");
        connection.close();
    }

    private static void workbook(Connection connection) {
        List<String[]> suppliers = new ArrayList<>();
        try (Statement statement = connection.createStatement(); ResultSet rows = statement.executeQuery("SELECT SupplierId, SupplierName FROM OcuDocket_BI_Tableau.Suppliers")) {
            while (rows.next()) {
                suppliers.add(new String[] {rows.getString(1), rows.getString(2)});
            }
        } catch (SQLException e) {
            System.out.println("workbook failed suppliers " + (-Math.abs(e.getErrorCode())));
            return;
        }
        for (String[] supplier : suppliers) {
            System.out.println("workbook name " + supplier[0] + " " + supplier[1]);
            long[] late = pick(connection, "late", LATE_TABLE, supplier[1], null);
            List<String> ids = new ArrayList<>();
            long[] stake = pick(connection, "stake", STAKE_TABLE, supplier[1], ids);
            if (late != null) {
                System.out.println("workbook late " + supplier[0] + " " + late[0] + " " + late[1]);
            }
            if (stake != null) {
                Collections.sort(ids);
                System.out.println("workbook stake " + supplier[0] + " " + stake[0] + " " + String.join(" ", ids));
            }
            long[] ordinalLate = pick(connection, "ordinal-late", LATE_ORDINAL, supplier[1], null);
            long[] ordinalStake = pick(connection, "ordinal-stake", STAKE_ORDINAL, supplier[1], new ArrayList<String>());
            if (ordinalLate != null && ordinalStake != null) {
                System.out.println("workbook ordinal " + supplier[0] + " " + ordinalLate[0] + " " + ordinalStake[0]);
            }
        }
        long[] late = pick(connection, "none-late", LATE_TABLE, "No such supplier", null);
        long[] stake = pick(connection, "none-stake", STAKE_TABLE, "No such supplier", new ArrayList<String>());
        if (late != null && stake != null) {
            System.out.println("workbook none " + late[0] + " " + stake[0]);
        }
        try (Statement statement = connection.createStatement()) {
            long first = single(statement, "SELECT COUNT(*) FROM OcuDocket_BI_Tableau.LateShipments");
            long second = single(statement, "SELECT COUNT(*) FROM OcuDocket_BI_Tableau.OrdersAtStake");
            System.out.println("workbook all " + first + " " + second);
        } catch (SQLException e) {
            System.out.println("workbook failed all " + (-Math.abs(e.getErrorCode())));
        }
    }

    // Runs a worksheet's statement with the supplier's name bound; returns {rows, sum of DaysLate (the fourth column; 0 when ids is
    // given)}, and fills ids with the first column of each row when ids is not null. A failure prints its line and returns null.
    private static long[] pick(Connection connection, String label, String sql, String name, List<String> ids) {
        try (PreparedStatement statement = connection.prepareStatement(sql)) {
            statement.setString(1, name);
            long rowCount = 0;
            long sum = 0;
            try (ResultSet rows = statement.executeQuery()) {
                while (rows.next()) {
                    rowCount++;
                    if (ids != null) {
                        ids.add(rows.getString(1));
                    } else {
                        sum += rows.getLong(4);
                    }
                }
            }
            return new long[] {rowCount, sum};
        } catch (SQLException e) {
            System.out.println("workbook failed " + label + " " + (-Math.abs(e.getErrorCode())));
            return null;
        }
    }

    private static long single(Statement statement, String sql) throws SQLException {
        try (ResultSet rows = statement.executeQuery(sql)) {
            rows.next();
            return rows.getLong(1);
        }
    }

    private static void count(Connection connection, String label, String sql) throws SQLException {
        try (Statement statement = connection.createStatement(); ResultSet rows = statement.executeQuery(sql)) {
            rows.next();
            System.out.println("count " + label + " " + rows.getLong(1));
        }
    }

    private static void grouped(Connection connection, String label, String sql) throws SQLException {
        try (Statement statement = connection.createStatement(); ResultSet rows = statement.executeQuery(sql)) {
            while (rows.next()) {
                System.out.println(label + " " + rows.getString(1) + " " + rows.getLong(2));
            }
        }
    }

    private static void refuse(Connection connection, String label, String sql) {
        try (Statement statement = connection.createStatement()) {
            statement.execute(sql);
            System.out.println("allowed " + label);
        } catch (SQLException e) {
            System.out.println("refused " + label + " " + (-Math.abs(e.getErrorCode())));
        }
    }
}
