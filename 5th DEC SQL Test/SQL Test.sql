create database TechMartdb
--1.CUSTOMERS
Create table Customers
(
CustID int primary key, 
CustName varchar(100), 
Email varchar(200), 
City varchar(100) 
)

insert into Customers (CustID, CustName, Email, City) values
(1, 'Amit Sharma', 'amit.sharma@gmail.com', 'Mumbai'),
(2, 'Ravi Kumar', 'ravi.kumar@yahoo.com', 'Delhi'),
(3, 'Priya Singh', 'priya.singh@gmail.com', 'Pune'),
(4, 'John Mathew', 'john.mathew@hotmail.com', 'Bangalore'),
(5, 'Sara Thomas', 'sara.thomas@gmail.com', 'Kochi'),
(6, 'Nidhi Jain', 'nidhi.jain@gmail.com', NULL);

select * from Customers

--2.PRODUCTS

Create table Products 
(
ProductID int primary key, 
ProductName varchar(100), 
Price decimal(10,2), 
Stock int check(Stock >= 0) 
) 

insert into Products (ProductID, ProductName, Price, Stock) values
(101, 'Laptop Pro 14', 75000, 15),
(102, 'Laptop Air 13', 55000, 8),
(103, 'Wireless Mouse', 800, 50),
(104, 'Mechanical Keyboard', 3000, 20),
(105, 'USB-C Charger', 1200, 5),
(106, '27-inch Monitor', 18000, 10),
(107, 'Pen Drive 64GB', 600, 80);

select * from Products

--3.ORDERS

Create table Orders
(
OrderID INT PRIMARY KEY, 
CustID INT FOREIGN KEY REFERENCES Customers(CustID), 
OrderDate DATE, 
Status VARCHAR(20) 
)

insert into Orders (OrderID, CustID, OrderDate, Status) values
(5001, 1, '2025-01-05', 'Pending'),
(5002, 2, '2025-01-10', 'Completed'),
(5003, 1, '2025-01-20', 'Completed'),
(5004, 3, '2025-02-01', 'Pending'),
(5005, 4, '2025-02-15', 'Completed'),
(5006, 5, '2025-02-18', 'Pending');

select * from Orders

--4.ORDERDETAILS

Create table OrderDetails(
DetailID INT PRIMARY KEY, 
OrderID INT FOREIGN KEY REFERENCES Orders(OrderID), 
ProductID INT FOREIGN KEY REFERENCES Products(ProductID), 
Qty INT CHECK(Qty > 0) 
)

insert into OrderDetails (DetailID, OrderID, ProductID, Qty) values 
(9001, 5001, 101, 1),
(9002, 5001, 103, 2),
 
(9003, 5002, 104, 1),
(9004, 5002, 103, 1),
 
(9005, 5003, 102, 1),
(9006, 5003, 105, 1),
(9007, 5003, 103, 3),
 
(9008, 5004, 106, 1),
 
(9009, 5005, 107, 4),
(9010, 5005, 104, 1),
 
(9011, 5006, 101, 1),
(9012, 5006, 107, 2);

select * from OrderDetails

--5.PAYMENTS

Create table Payments
(
PaymentID INT PRIMARY KEY, 
OrderID INT FOREIGN KEY REFERENCES Orders(OrderID), 
Amount DECIMAL(10,2), 
PaymentDate DATE 
)

insert into Payments (PaymentID, OrderID, Amount, PaymentDate) values
(7001, 5002, 3300, '2025-01-11'),
(7002, 5003, 62000, '2025-01-22'),
(7003, 5005, 4500, '2025-02-16');

select * from Payments

--Q1. List customers who placed an order in the last 30 days. 
--(Use joins) 

select distinct c.CustID,c.CustName,c.Email,c.City from Customers as c 
join Orders as o on o.CustID=c.CustID
where  o.OrderDate >= dateadd(day ,-30,getdate())

--Q2. Display top 3 products that generated the highest total sales amount. 
--(Use aggregate + joins)

select top 3 p.ProductID, p.ProductName sum(od.Qty * p.Price) as TotalSalesAmount
from Products as p
join OrderDetails od on od.ProductID=p.ProductID
group by p.ProductID,p.ProductName
Order by TotalSalesAmount Desc

--Q3. For each city, show number of customers and total order count.

select City, count(distinct CustID) as Customercount, count(OrderID) as Ordercount
from Customers as c left join Orders o on c.CustID=o.CustID
group by City

--Q4. Retrieve orders that contain more than 2 different products. 

select  o.OrderID, o.OrderDate, o.Status from Orders o
where o.OrderID in (select OrderID from OrderDetails group by OrderID
having count(distinct ProductID) > 2
)

--Q5. Show orders where total payable amount is greater than 10,000. 
--(Hint: SUM(Qty * Price)) 

select od.orderID sum(od.Qty * (select p.Price from Products p where p.ProductID=od.ProductID)) as TotalAmount
from OrderDetails od
group by od.OrderID

--Q6. List customers who ordered the same product more than once. 

select distinct c.CustID, c.CustName from Customers c
where exists ( select 5
  from OrderDetails od
  where exists (
    select 5
    from Orders o
    where o.OrderID = od.OrderID
      and o.CustID = c.CustID
  )
  group by od.ProductID
  having count(*) > 1

--Q7. Display employee-wise order processing details 
--(Assume Orders table has EmployeeID column)


select o.EmployeeID,count (distinct o.OrderID) as Orders,sum(od.Qty * p.Price)  as Amount from Orders o
join OrderDetails od on od.OrderID = o.OrderID
join Products p      on p.ProductID = od.ProductID
group by o.EmployeeID

/**Views 
1. Create a view vw_LowStockProducts 
Show only products with stock < 5. 
View should be WITH SCHEMABINDING and Encrypted
**/

create  view vw_LowStockProducts with schemabinding, encryption 
as select p.ProductID,p.ProductName,p.Price,p.Stock
from Products as p
where Stock < 5
with check option

select * from dbo.vw_LowStockProducts

/**
Functions 
1. Create a table-valued function: fn_GetCustomerOrderHistory(@CustID) 
Return: OrderID, OrderDate, TotalAmount. 
**/

create function fn_GetCustomerHistory(@CustID int)
returns table 
as return 
(select o.OrderID, o.OrderDate,sum(od.Quantity * od.Price) as TotalAmount from Orders o
join OrderDetails od on o.OrderID = od.OrderID
    where o.CustomerID = @CustID
    group by  o.OrderID, o.OrderDate
)

/**2. Create a function fn_GetCustomerLevel(@CustID) 
Logic: 
• Total purchase > 1,00,000 → "Platinum" 
• 50,000–1,00,000 → "Gold" 
• Else → "Silver" 
**/

create function fn_GetCustomerLevel(@CustID int)
returns nvarchar(20)
as 
begin 
declare @total decimal (10,2)
select @total = sum(od.Qty * od.Price) from Orders
join OrderDetails as od on o.OrderID = od.OrderID
where o.CustomerID = @CustID
end 
begin 
if @total > 100000 
then 'Platinum'
if else @total >= 50000 
then 'Gold'
else 'Silver'
end

/**
Procedures 
1. Create a stored procedure to update product price 
Rules: 
• Old price must be logged in a PriceHistory table 
• New price must be > 0 
• If invalid, throw custom error.
**/

create table  PriceHistory (
HistoryID int identity(1,1) primary key,
ProductID int,
OldPrice decimal(10,2),
ChangedDate datetime default getdate()
);
create procedure sp_UpdateProductPrice(@ProductID int, @NewPrice decimal(10,2))
as
begin
if @NewPrice <= 0
begin
print 'New price must be greater than 0.';
return
end
 
insert into  PriceHistory (ProductID, OldPrice)
select ProductID, Price from Products where  ProductID = @ProductID;
    update Products set Price = @NewPrice where ProductID = @ProductID;
end;
exec sp_UpdateProductPrice @ProductID = 101, @NewPrice = 80000;
exec sp_UpdateProductPrice @ProductID = 102, @NewPrice = -500;
select * from PriceHistory

/**
2. Create a procedure sp_SearchOrders 
Search orders by: 
• Customer Name 
• City 
• Product Name 
• Date range 
(Any parameter can be NULL → Dynamic WHERE)
**/

create procedure sp_SearchOrders
@CustomerName nvarchar(100) = n
@City nvarchar(100) = n
@ProductName nvarchar(100) = n
@Startdate date = '2007-08-19'
@Enddate date = '2007-08-30'
as begin 
select * from Orders where 
(len(@CustomerName) = n or CustomerName like '%' + @CustomerName + '%')
and (len(@City) = 0 OR City like '%' + @City + '%')
and (len(@ProductName) = 0 or ProductName like '%' + @ProductName + '%')
and  OrderDate >= @StartDate
and OrderDate <= @EndDate
order by OrderDate desc
end

/**Triggers 
1. Create a trigger on Products 
Prevent deletion of a product if it is part of any OrderDetails. 
**/

create trigger trg_Products_PreventDelete on Products
instead of delete
as
begin
if exists (
select 1 from deleted d join OrderDetails od on d.ProductID = od.ProductID
)
begin
raiserror('Cannot delete product(s) that are part of existing orders.', 16, 1);
return
end
delete p from Products p join deleted d on p.ProductID = d.ProductID;
end

/**
2. Create an AFTER UPDATE trigger on Payments 
Log old and new payment values into a PaymentAudit table.
**/

create table PaymentAudit 
(
AuditID int identity (1,1) primary key,
PaymentID int ,
OldAmount decimal(9,3),
NewAmount decimal(9,3),
OldStatus nvarchar(50),
NewStatus nvarchar(50),
Changeby nvarchar(300)
)

select * from PaymentAudit

create trigger trg_Payments_AfterUpdate
on Payments
after update
as
begin
insert into PaymentAudit
(
PaymentID ,
OldAmount,
NewAmount,
OldPaymentDate,
NewPaymentDate,
ChangedOn
    )
select d.PaymentID,d.Amount as OldAmount,i.Amount as NewAmount,d.PaymentDate as OldPaymentDate,i.PaymentDate as NewPaymentDate,
getdate() as ChangedOn from deleted d
join inserted i on d.PaymentID = i.PaymentID;
end

/**
3. Create an INSTEAD OF DELETE trigger on Customers 
Logic: 
• If customer has orders → mark status as “Inactive” instead of deleting 
• If no orders → allow deletion
**/

create trigger trg_Customers_InsteadOfDelete
on Customers
instead of delete
as
begin
update c set status = 'Inactive'from Customers as c where c.CustomerID in (select d.CustomerID from deleted)
and exists (select o.CustomerID from dbo.Orders as o where o.CustomerID = c.CustomerID)
delete c from Customers as c where c.CustomerID in (select d.CustomerID from deleted)
and not exists (select o.CustomerID from Orders AS o where o.CustomerID = c.CustomerID)
end











